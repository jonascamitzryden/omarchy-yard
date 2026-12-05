import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PopupCard {
  id: popup
  contentWidth: popup.fittedContentWidth(Style.space(700))
  contentHeight: popup.fittedContentHeight(Style.space(460), Style.space(560))

  readonly property var phrases: owner && owner.phrases ? owner.phrases : null
  readonly property string statusText: {
    if (!owner || !phrases) return ""
    if (owner.trouble !== "") return owner.trouble
    if (owner.statusReady && !owner.miseReady) return phrases.t("card.miseMissing")
    if (owner.notice !== "") return owner.notice
    if (owner.busyLine !== "") return owner.busyLine
    if (!owner.statusReady) return phrases.t("card.reading")
    return ""
  }
  readonly property bool statusUrgent: owner && (owner.trouble !== "" || (owner.statusReady && !owner.miseReady))

  function showPage() {
    if (!owner) return
    var file = "ApplicationsPane.qml"
    if (owner.page === "services") file = "ServicesPane.qml"
    else if (owner.page === "php") file = "RuntimesPane.qml"
    var current = pages.source.toString()
    if (current.length > 0 && current.lastIndexOf(file) === current.length - file.length) return
    pages.setSource(file, { host: owner })
  }

  Component.onCompleted: showPage()

  Item {
    id: shell
    anchors.fill: parent

    Column {
      id: nav
      width: parent.width
      height: implicitHeight
      spacing: Style.space(8)

      Item {
        width: parent.width
        height: pagesNav.implicitHeight

        Row {
          id: pagesNav
          spacing: Style.space(6)

          Button {
            text: popup.phrases ? popup.phrases.t("nav.applications") : ""
            bordered: true
            selected: popup.owner && popup.owner.page === "apps"
            fontSize: Style.font.bodySmall
            onClicked: {
              if (!popup.owner) return
              popup.owner.page = "apps"
              popup.showPage()
            }
          }
          Button {
            text: popup.phrases ? popup.phrases.t("nav.services") : ""
            bordered: true
            selected: popup.owner && popup.owner.page === "services"
            fontSize: Style.font.bodySmall
            onClicked: {
              if (!popup.owner) return
              popup.owner.page = "services"
              popup.showPage()
            }
          }
          Button {
            text: popup.phrases ? popup.phrases.t("nav.php") : ""
            bordered: true
            selected: popup.owner && popup.owner.page === "php"
            fontSize: Style.font.bodySmall
            onClicked: {
              if (!popup.owner) return
              popup.owner.page = "php"
              popup.showPage()
            }
          }
        }

        Button {
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: popup.phrases ? popup.phrases.t("nav.quit") : ""
          bordered: true
          fontSize: Style.font.bodySmall
          onClicked: {
            if (popup.owner) popup.owner.close()
          }
        }
      }

      PlainText {
        visible: popup.statusText !== ""
        width: parent.width
        text: popup.statusText
        color: popup.statusUrgent ? Commons.Color.urgent : Commons.Color.popups.text
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        font.pixelSize: Style.font.bodySmall
      }
    }

    Loader {
      id: pages
      anchors.top: nav.bottom
      anchors.topMargin: Style.space(8)
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
    }
  }
}
