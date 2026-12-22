import QtQuick

Text {
    font.family: Typography.sans
    font.variableAxes: font.family === Typography.sans ? Typography.sansAxes : ({})
}
