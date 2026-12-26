import QtQuick
import QtQuick.Effects

// Image cropped into a rounded shape (circle by default): MultiEffect mask whose maskSource is
// a white rounded Rectangle rendered into its own layer.
Item {
    id: root
    property string src: ""
    property int sourceSize: 64
    property real corner: height / 2

    Item {
        id: maskItem
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle {
            anchors.fill: parent
            radius: root.corner
            color: "white"
        }
    }

    Image {
        anchors.fill: parent
        source: root.src
        sourceSize: Qt.size(root.sourceSize, root.sourceSize)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: maskItem
        }
    }
}
