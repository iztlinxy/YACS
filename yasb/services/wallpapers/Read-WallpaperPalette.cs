// SPDX-License-Identifier: GPL-3.0-only
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.IO;
using System.Web.Script.Serialization;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using Microsoft.Win32;
using Color = System.Drawing.Color;

internal static class WallpaperPalette
{
    const int ToneCount = 22;
    const int HueBins = 36;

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
            byte[] pixels = LoadWallpaper(args.FirstOrDefault());
            if (pixels == null) return 0;

            var palettes = BuildPalettes(pixels);
            if (palettes != null)
                Console.WriteLine(new JavaScriptSerializer().Serialize(palettes));
            return 0;
        }
        catch (Exception error)
        {
            Console.Error.WriteLine(error.Message);
            return 1;
        }
    }

    static byte[] LoadWallpaper(string path)
    {
        string appData = Environment.GetEnvironmentVariable("APPDATA")
            ?? Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);
        string cached = Path.Combine(appData, @"Microsoft\Windows\Themes\TranscodedWallpaper");
        if (String.IsNullOrEmpty(path))
        {
            using (var desktop = Registry.CurrentUser.OpenSubKey(@"Control Panel\Desktop"))
                path = desktop == null ? null : desktop.GetValue("WallPaper") as string;
            if (!File.Exists(path)) return File.Exists(cached) ? ReadPixels(cached) : null;
        }
        else if (!File.Exists(path))
            throw new FileNotFoundException("Wallpaper image not found.", path);

        try { return ReadPixels(path); }
        catch
        {
            // Explorer may have transcoded a format that this process cannot decode.
            if (String.Equals(path, cached, StringComparison.OrdinalIgnoreCase) || !File.Exists(cached)) throw;
            return ReadPixels(cached);
        }
    }

    static object BuildPalettes(byte[] pixels)
    {
        var bins = new Bin[4096];
        var stats = new Statistics();
        for (int i = 0; i < pixels.Length; i += 4)
        {
            if (pixels[i + 3] == 0) continue;
            int r = pixels[i + 2], g = pixels[i + 1], b = pixels[i];
            int key = ((r >> 4) << 8) | (g & 240) | (b >> 4);
            bins[key].Add(r, g, b);
            stats.Add(r, g, b);
        }
        if (stats.n == 0) return null;
        var dominant = bins.Where(bin => bin.count > 0).OrderByDescending(bin => bin.count)
            .Take(ToneCount).Select(bin => bin.Mean()).ToArray();
        var tones = dominant.OrderBy(Luminance).ToArray();
        Color primary = dominant[0], secondary = primary;
        bool extracted = tones.Length >= 10;
        if (!extracted) ExtractSeeds(pixels, out primary, out secondary);
        return new
        {
            analysis = stats.Analyse(primary),
            colors = dominant.Select(Hex).ToArray(),
            extracted,
            dark = extracted ? FromTones(tones, true) : ThemePalette(primary, secondary, true),
            light = extracted ? FromTones(tones.Reverse().ToArray(), false) : ThemePalette(primary, secondary, false)
        };
    }

    // Same 4-bit RGB buckets and mean colours as tests/manual/Show-WallpaperPalette.ps1.
    struct Bin
    {
        public long count, red, green, blue;
        public void Add(int r, int g, int b)
        {
            count++; red += r; green += g; blue += b;
        }
        public Color Mean()
        {
            return Color.FromArgb((int)Math.Round((double)red / count),
                (int)Math.Round((double)green / count), (int)Math.Round((double)blue / count));
        }
    }

    static string Hex(Color c) { return String.Format("#{0:x2}{1:x2}{2:x2}", c.R, c.G, c.B); }

    static double Luminance(Color c)
    {
        return 0.2126 * LinearChannel(c.R / 255.0) + 0.7152 * LinearChannel(c.G / 255.0)
            + 0.0722 * LinearChannel(c.B / 255.0);
    }

    static Color Ink(Color background, Color preferred, Color extreme, bool dark)
    {
        double bg = Luminance(background) + 0.05;
        double fg = Luminance(preferred) + 0.05;
        if ((dark ? fg / bg : bg / fg) >= 4.5) return preferred;
        fg = Luminance(extreme) + 0.05;
        if ((dark ? fg / bg : bg / fg) >= 4.5) return extreme;
        return dark ? Color.White : Color.Black;
    }

    static Dictionary<string, string> FromTones(Color[] tones, bool dark)
    {
        // Match Show-WallpaperScheme.ps1. Keep enough contrast even on low-range photos.
        Func<int, Color> tone = i => tones[(int)Math.Round(i * (tones.Length - 1) / 21.0)];
        var result = new Dictionary<string, string>();
        string[] surfaces = { "lowest", "surface", "frame", "low", "card", "control", "hover", "selection", "pressed" };
        int[] ranks = { 0, 1, 2, 3, 4, 6, 7, 8, 9 };
        Color edge = tone(0);
        for (int i = 0; i < surfaces.Length; i++)
        {
            Color c = tone(ranks[i]);
            double limit = dark ? 0.025 + i * 0.017 : 0.80 - i * 0.069;
            while (dark ? Luminance(c) > limit : Luminance(c) < limit)
                c = Color.FromArgb(Shift(c.R, dark), Shift(c.G, dark), Shift(c.B, dark));
            result[surfaces[i]] = Hex(c);
            if (i == 0 || (dark ? Luminance(c) > Luminance(edge) : Luminance(c) < Luminance(edge)))
                edge = c;
        }
        result["divider"] = Hex(tone(10));
        result["outline"] = Hex(tone(12));
        result["secondary"] = Hex(Ink(edge, tone(16), tone(21), dark));
        result["muted"] = Hex(Ink(edge, tone(18), tone(21), dark));
        result["text"] = Hex(Ink(edge, tone(21), tone(21), dark));
        Color accent = Ink(edge, tone(19), tone(21), dark);
        result["accent"] = Hex(accent);
        result["ink"] = Hex(Ink(accent, tone(0), tone(0), !dark));
        return result;
    }

    static int Shift(int channel, bool dark)
    {
        return dark ? channel * 9 / 10 : 255 - (255 - channel) * 9 / 10;
    }

    struct Statistics
    {
        public double n;
        double r, g, b, rg2, yb2;
        public void Add(double red, double green, double blue)
        {
            double rg = red - green, yb = (red + green) / 2 - blue;
            r += red; g += green; b += blue;
            rg2 += rg * rg; yb2 += yb * yb;
            n++;
        }
        public object Analyse(Color primary)
        {
            r /= n; g /= n; b /= n;
            double meanRg = r - g, meanYb = (r + g) / 2 - b;
            double squared = meanRg * meanRg + meanYb * meanYb;
            double colourfulness = Math.Sqrt(Math.Max(0, (rg2 + yb2) / n - squared)) + 0.3 * Math.Sqrt(squared);
            double y = 0.2126 * LinearChannel(Math.Round(r) / 255) +
                       0.7152 * LinearChannel(Math.Round(g) / 255) +
                       0.0722 * LinearChannel(Math.Round(b) / 255);
            double tone = y > 216.0 / 24389 ? 116 * Math.Pow(y, 1.0 / 3) - 16 : 24389.0 / 27 * y;
            return new {
                seed = Hex(primary),
                flavour = colourfulness < 10 ? "neutral" : colourfulness < 20 ? "content" : "tonalspot",
                dark = tone <= 60
            };
        }

    }

    static byte[] ReadPixels(string path)
    {
        using (var stream = File.OpenRead(path))
        {
            // Keep the stream open through CopyPixels so WIC can decode on demand.
            var frame = BitmapFrame.Create(stream, BitmapCreateOptions.None, BitmapCacheOption.None);
            var bitmap = new FormatConvertedBitmap(frame, PixelFormats.Bgra32, null, 0);
            int stride = checked(bitmap.PixelWidth * 4);
            var pixels = new byte[checked(stride * bitmap.PixelHeight)];
            bitmap.CopyPixels(pixels, stride, 0);
            return pixels;
        }
    }

    static void ExtractSeeds(byte[] pixels, out Color primaryColor, out Color secondaryColor)
    {
        var weights = new double[HueBins];
        var redSums = new double[HueBins];
        var greenSums = new double[HueBins];
        var blueSums = new double[HueBins];
        for (int offset = 0; offset < pixels.Length; offset += 4)
        {
            int alpha = pixels[offset + 3];
            if (alpha == 0) continue;
            int red = pixels[offset + 2];
            int green = pixels[offset + 1];
            int blue = pixels[offset];
            int chroma = Math.Max(red, Math.Max(green, blue)) - Math.Min(red, Math.Min(green, blue));
            if (chroma < 20) continue;
            double hue = Color.FromArgb(red, green, blue).GetHue();
            int bin = (int)Math.Floor((hue + 5) / 10) % HueBins;
            // Limit how much a small saturated detail can outweigh a broad muted area.
            int sample = Math.Min(chroma, 128) * alpha;
            weights[bin] += sample;
            redSums[bin] += red * sample;
            greenSums[bin] += green * sample;
            blueSums[bin] += blue * sample;
        }

        primaryColor = secondaryColor = Color.Gray;
        // Overlapping 30-degree windows keep nearby hues together across bin boundaries.
        int primary = StrongestWindow(weights, -1);
        if (primary < 0) return;
        int secondary = StrongestWindow(weights, primary);
        primaryColor = AverageColor(primary, weights, redSums, greenSums, blueSums);
        secondaryColor = secondary < 0 ? primaryColor :
            AverageColor(secondary, weights, redSums, greenSums, blueSums);
    }

    static double Window(double[] values, int bin)
    {
        return values[(bin + HueBins - 1) % HueBins] + values[bin] + values[(bin + 1) % HueBins];
    }

    static int StrongestWindow(double[] weights, int primary)
    {
        double best = primary < 0 ? 0 : Window(weights, primary) * 0.12;
        int winner = -1;
        for (int bin = 0; bin < HueBins; bin++)
        {
            int distance = Math.Abs(bin - primary);
            if (primary >= 0 && Math.Min(distance, HueBins - distance) < 6) continue;
            double score = Window(weights, bin);
            if (score > best || (score == best && winner >= 0 && weights[bin] > weights[winner]))
            {
                best = score;
                winner = bin;
            }
        }
        return winner;
    }

    static Color AverageColor(int bin, double[] weights, double[] redSums, double[] greenSums, double[] blueSums)
    {
        double weight = Window(weights, bin);
        return Color.FromArgb(
            (int)Math.Round(Window(redSums, bin) / weight),
            (int)Math.Round(Window(greenSums, bin) / weight),
            (int)Math.Round(Window(blueSums, bin) / weight));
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
        return new Rgb(HslChannel(hue, chroma, minimum, 0), HslChannel(hue, chroma, minimum, 8),
                       HslChannel(hue, chroma, minimum, 4));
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
