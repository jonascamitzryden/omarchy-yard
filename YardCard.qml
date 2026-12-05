import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: card

  property var owner: null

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
          text: card.phrases ? card.phrases.t("nav.applications") : ""
          bordered: true
          selected: card.owner && card.owner.page === "apps"
          fontSize: Style.font.bodySmall
          onClicked: {
            if (!card.owner) return
            card.owner.page = "apps"
            card.showPage()
          }
        }
        Button {
          text: card.phrases ? card.phrases.t("nav.services") : ""
          bordered: true
          selected: card.owner && card.owner.page === "services"
          fontSize: Style.font.bodySmall
          onClicked: {
            if (!card.owner) return
            card.owner.page = "services"
            card.showPage()
          }
        }
        Button {
          text: card.phrases ? card.phrases.t("nav.php") : ""
          bordered: true
          selected: card.owner && card.owner.page === "php"
          fontSize: Style.font.bodySmall
          onClicked: {
            if (!card.owner) return
            card.owner.page = "php"
            card.showPage()
          }
        }
      }

      Button {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: card.phrases ? card.phrases.t("nav.quit") : ""
        bordered: true
        fontSize: Style.font.bodySmall
        onClicked: {
          if (card.owner) card.owner.close()
        }
      }
    }

    PlainText {
      visible: card.statusText !== ""
      width: parent.width
      text: card.statusText
      color: card.statusUrgent ? Commons.Color.urgent : Commons.Color.popups.text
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
