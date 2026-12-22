// SPDX-License-Identifier: GPL-3.0-only
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Web.Script.Serialization;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using Color = System.Drawing.Color;

internal static class WallpaperPalette
{
    const int SampleSize = 48;
    const int HueBins = 12;

    [STAThread]
    static int Main(string[] args)
    {
        if (args.Length > 1)
        {
            Console.Error.WriteLine("Usage: Read-WallpaperPalette.exe [wallpaper path]");
            return 1;
        }

        try
        {
            string appData = Environment.GetEnvironmentVariable("APPDATA")
                ?? Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
            string cached = Path.Combine(appData, @"Microsoft\Windows\Themes\TranscodedWallpaper");
            string path = args.Length == 1 ? args[0] : null;
            if (String.IsNullOrEmpty(path))
            {
                using (var desktop = Registry.CurrentUser.OpenSubKey(@"Control Panel\Desktop"))
                    path = desktop == null ? null : desktop.GetValue("WallPaper") as string;
                if (!File.Exists(path)) path = cached;
                if (!File.Exists(path)) return 0;
            }
            if (!File.Exists(path)) throw new FileNotFoundException("Wallpaper image not found.", path);

            byte[] pixels;
            try { pixels = ReadPixels(path); }
            catch
            {
                // Explorer may have transcoded a format that this process cannot decode.
                if (String.Equals(path, cached, StringComparison.OrdinalIgnoreCase) || !File.Exists(cached)) throw;
                pixels = ReadPixels(cached);
            }

            Color primary, secondary;
            if (TryExtractSeeds(pixels, out primary, out secondary))
            {
                var palettes = new
                {
                    dark = ThemePalette(primary, secondary, true),
                    light = ThemePalette(primary, secondary, false)
                };
                Console.WriteLine(new JavaScriptSerializer().Serialize(palettes));
            }
            return 0;
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error.Message);
            return 1;
        }
    }

    static byte[] ReadPixels(string path)
    {
        using (var stream = File.OpenRead(path))
        {
            // Keep the stream open through CopyPixels so WIC can decode on demand.
            var frame = BitmapFrame.Create(stream, BitmapCreateOptions.None, BitmapCacheOption.None);
            double scale = Math.Min(1.0, (double)SampleSize / Math.Max(frame.PixelWidth, frame.PixelHeight));
            double width = Math.Max(1.0, Math.Round(frame.PixelWidth * scale));
            double height = Math.Max(1.0, Math.Round(frame.PixelHeight * scale));
            var transform = new ScaleTransform(width / frame.PixelWidth, height / frame.PixelHeight);
            var thumbnail = new TransformedBitmap(frame, transform);
            var bitmap = new FormatConvertedBitmap(thumbnail, PixelFormats.Bgra32, null, 0);
            int stride = bitmap.PixelWidth * 4;
            var pixels = new byte[stride * bitmap.PixelHeight];
            bitmap.CopyPixels(pixels, stride, 0);
            return pixels;
        }
    }

    static bool TryExtractSeeds(byte[] pixels, out Color primaryColor, out Color secondaryColor)
    {
        var weights = new double[HueBins];
        var redSums = new double[HueBins];
        var greenSums = new double[HueBins];
        var blueSums = new double[HueBins];
        bool hasPixels = false;
        for (int offset = 0; offset < pixels.Length; offset += 4)
        {
            int alpha = pixels[offset + 3];
            if (alpha < 128) continue;
            hasPixels = true;
            int red = pixels[offset + 2];
            int green = pixels[offset + 1];
            int blue = pixels[offset];
            int chroma = Math.Max(red, Math.Max(green, blue)) - Math.Min(red, Math.Min(green, blue));
            if (chroma < 20) continue;
            double hue = Color.FromArgb(red, green, blue).GetHue();
            int bin = (int)Math.Floor((hue + 15) / 30) % HueBins;
            int sample = chroma * alpha;
            weights[bin] += sample;
            redSums[bin] += red * sample;
            greenSums[bin] += green * sample;
            blueSums[bin] += blue * sample;
        }

        primaryColor = secondaryColor = Color.Gray;
        if (!hasPixels) return false;
        int primary = 0;
        for (int bin = 1; bin < HueBins; bin++)
            if (weights[bin] > weights[primary]) primary = bin;
        if (weights[primary] == 0) return true;

        int secondary = primary;
        double best = weights[primary] * 0.12;
        for (int bin = 0; bin < HueBins; bin++)
        {
            int distance = Math.Abs(bin - primary);
            if (distance < 2 || distance > HueBins - 2 || weights[bin] <= best) continue;
            best = weights[bin];
            secondary = bin;
        }

        primaryColor = AverageColor(primary, weights, redSums, greenSums, blueSums);
        secondaryColor = AverageColor(secondary, weights, redSums, greenSums, blueSums);
        return true;
    }

    static Color AverageColor(int bin, double[] weights, double[] redSums, double[] greenSums, double[] blueSums)
    {
        return Color.FromArgb(
            (int)Math.Round(redSums[bin] / weights[bin]), (int)Math.Round(greenSums[bin] / weights[bin]),
            (int)Math.Round(blueSums[bin] / weights[bin]));
    }

    // Adapted by YACS from caelestia-dots/shell, services/Colours.qml (M3Palette).
    static Dictionary<string, string> ThemePalette(Color primary, Color secondary, bool dark)
    {
        Oklch source = ToOklch(new Rgb(primary.R / 255.0, primary.G / 255.0, primary.B / 255.0));
        Oklch support = ToOklch(new Rgb(secondary.R / 255.0, secondary.G / 255.0, secondary.B / 255.0));
        if (!dark) return LightPalette(source, support);

        Rgb frame = DarkFrame(primary);
        Oklch frameTone = ToOklch(frame);
        double sourceChroma = source.Chroma < 0.02 ? 0 : source.Chroma;
        double frameChroma = sourceChroma > 0 ? frameTone.Chroma : 0;
        double hue = frameTone.Hue;
        double secondaryHue = NearbyHue(hue, support, Math.PI / 10); // 18 degrees

        double surfaceLightness = Math.Max(0.16, frameTone.Lightness - 0.06);
        double surfaceChroma = Math.Min(0.04, frameChroma * 0.72);
        double selectionLightness = Math.Min(0.47, frameTone.Lightness + 0.105);
        double selectionChroma = Math.Min(0.073, frameChroma * 0.78);
        double cardLightness = selectionLightness - 0.045;
        double pressedLightness = selectionLightness - 0.021;
        double darkAccentChroma = Math.Min(0.105, sourceChroma * 0.56);
        return new Dictionary<string, string>
        {
            { "frame", frame.Hex() },
            { "surface", FromOklch(surfaceLightness, surfaceChroma, hue) },
            { "lowest", FromOklch(surfaceLightness - 0.025, surfaceChroma * 0.75, hue) },
            { "low", FromOklch((surfaceLightness + cardLightness) / 2, surfaceChroma, hue) },
            { "card", FromOklch(cardLightness, selectionChroma * 0.86, hue) },
            { "control", FromOklch((cardLightness + pressedLightness) / 2, selectionChroma * 0.86, hue) },
            { "hover", FromOklch((pressedLightness + selectionLightness) / 2, selectionChroma * 0.92, hue) },
            { "selection", FromOklch(selectionLightness, selectionChroma, hue) },
            { "pressed", FromOklch(pressedLightness, selectionChroma * 0.92, hue) },
            { "accent", FromOklch(0.82, darkAccentChroma, hue) },
            { "secondary", FromOklch(0.75, Math.Min(0.065, darkAccentChroma * 0.70), secondaryHue) },
            { "text", FromOklch(0.94, Math.Min(0.009, sourceChroma * 0.10), hue) },
            { "muted", FromOklch(0.90, Math.Min(0.012, sourceChroma * 0.14), hue) },
            { "ink", FromOklch(0.20, Math.Min(0.025, sourceChroma * 0.25), hue) },
            { "outline", FromOklch(0.70, Math.Min(0.018, sourceChroma * 0.16), hue) },
            { "divider", FromOklch(selectionLightness + 0.055, Math.Min(0.03, frameChroma * 0.45), hue) }
        };
    }

    static Dictionary<string, string> LightPalette(Oklch source, Oklch support)
    {
        double hue = source.Hue;
        double sourceChroma = source.Chroma < 0.02 ? 0 : source.Chroma;
        double surfaceChroma = Math.Min(0.012, sourceChroma * 0.14);
        double tint = Math.Min(0.043, sourceChroma * 0.45);
        double selectionChroma = Math.Min(0.072, sourceChroma * 0.62);
        double accentChroma = Math.Min(0.145, sourceChroma * 0.86);
        double secondaryHue = NearbyHue(hue, support, Math.PI * 2 / 15); // 24 degrees
        return new Dictionary<string, string>
        {
            { "frame", FromOklch(0.903, tint, hue) },
            { "surface", FromOklch(0.982, surfaceChroma * 0.65, hue) },
            { "lowest", FromOklch(0.995, surfaceChroma * 0.32, hue) },
            { "low", FromOklch(0.958, surfaceChroma, hue) },
            { "card", FromOklch(0.938, surfaceChroma * 1.55, hue) },
            { "control", FromOklch(0.912, tint * 0.66, hue) },
            { "hover", FromOklch(0.886, tint, hue) },
            { "selection", FromOklch(0.857, selectionChroma, hue) },
            { "pressed", FromOklch(0.823, selectionChroma * 0.95, hue) },
            { "accent", FromOklch(0.416, accentChroma, hue) },
            { "secondary", FromOklch(0.452, accentChroma * 0.64, secondaryHue) },
            { "text", FromOklch(0.228, tint * 0.44, hue) },
            { "muted", FromOklch(0.417, tint * 0.62, hue) },
            { "ink", FromOklch(0.99, surfaceChroma * 0.3, hue) },
            { "outline", FromOklch(0.465, tint * 0.66, hue) },
            { "divider", FromOklch(0.679, tint * 0.7, hue) }
        };
    }

    static double NearbyHue(double hue, Oklch support, double limit)
    {
        double difference = support.Chroma >= 0.02 ? (support.Hue - hue + 3 * Math.PI) % (2 * Math.PI) - Math.PI : 0;
        return hue + Math.Max(-limit, Math.Min(limit, difference));
    }

    static Rgb DarkFrame(Color seed)
    {
        // Match the HSL and RGB precision of the former QColor calculation.
        double hue = Quantize(seed.GetHue() / 360.0, 36000);
        double saturation = Quantize(Math.Sqrt(Quantize(seed.GetSaturation(), 65535)) * 0.72, 65535);
        double lightness = Quantize(0.22, 65535);
        double chroma = (1 - Math.Abs(2 * lightness - 1)) * saturation;
        double minimum = lightness - chroma / 2;
        return new Rgb(HslChannel(hue, chroma, minimum, 0),
            HslChannel(hue, chroma, minimum, 8), HslChannel(hue, chroma, minimum, 4));
    }

    static double HslChannel(double hue, double chroma, double minimum, int offset)
    {
        double position = (offset + hue * 12) % 12;
        double scale = Math.Max(-1, Math.Min(1, Math.Min(position - 3, 9 - position)));
        return Quantize(minimum + chroma * (1 - scale) / 2, 65535);
    }

    static Oklch ToOklch(Rgb color)
    {
        double r = LinearChannel(color.Red), g = LinearChannel(color.Green), b = LinearChannel(color.Blue);
        double l = Math.Pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3);
        double m = Math.Pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3);
        double s = Math.Pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3);
        double a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
        double labB = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
        return new Oklch(
            0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            Math.Sqrt(a * a + labB * labB), Math.Atan2(labB, a));
    }

    static string FromOklch(double lightness, double chroma, double hue)
    {
        double cos = Math.Cos(hue), sin = Math.Sin(hue);
        Rgb rgb = LinearRgb(lightness, chroma * cos, chroma * sin);
        if (!rgb.InGamut())
        {
            // Reduce chroma to fit sRGB while keeping lightness and hue.
            double lower = 0, upper = chroma;
            for (int i = 0; i < 16; i++)
            {
                double middle = (lower + upper) / 2;
                if (LinearRgb(lightness, middle * cos, middle * sin).InGamut()) lower = middle;
                else upper = middle;
            }
            rgb = LinearRgb(lightness, lower * cos, lower * sin);
        }
        return new Rgb(SrgbChannel(rgb.Red), SrgbChannel(rgb.Green), SrgbChannel(rgb.Blue)).Hex();
    }

    static Rgb LinearRgb(double lightness, double a, double b)
    {
        double l = Math.Pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3);
        double m = Math.Pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3);
        double s = Math.Pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3);
        return new Rgb(
            4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s);
    }

    static double LinearChannel(double value)
    {
        return value <= 0.04045 ? value / 12.92 : Math.Pow((value + 0.055) / 1.055, 2.4);
    }

    static double SrgbChannel(double value)
    {
        value = Math.Max(0, Math.Min(1, value));
        return value <= 0.0031308 ? 12.92 * value : 1.055 * Math.Pow(value, 1.0 / 2.4) - 0.055;
    }

    static double Quantize(double value, int steps)
    {
        return Math.Floor(value * steps + 0.5) / steps;
    }

    struct Rgb
    {
        public readonly double Red, Green, Blue;

        public Rgb(double red, double green, double blue)
        {
            Red = red;
            Green = green;
            Blue = blue;
        }

        public bool InGamut()
        {
            return Red >= 0 && Red <= 1 && Green >= 0 && Green <= 1 && Blue >= 0 && Blue <= 1;
        }

        public string Hex()
        {
            return String.Format(CultureInfo.InvariantCulture, "#{0:x2}{1:x2}{2:x2}",
                (int)Math.Floor(Red * 255 + 0.5), (int)Math.Floor(Green * 255 + 0.5),
                (int)Math.Floor(Blue * 255 + 0.5));
        }
    }

    struct Oklch
    {
        public readonly double Lightness, Chroma, Hue;

        public Oklch(double lightness, double chroma, double hue)
        {
            Lightness = lightness;
            Chroma = chroma;
            Hue = hue;
        }
    }
}
