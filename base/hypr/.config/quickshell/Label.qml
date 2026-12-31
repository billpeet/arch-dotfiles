import QtQuick

Text {
    property int size: 13
    color: Theme.text
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    font { family: Theme.font; pixelSize: size }
}
