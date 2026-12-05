import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root
  required property var host
  width: parent ? parent.width : 0
  height: parent ? parent.height : 0

  readonly property var phrases: host && host.phrases ? host.phrases : null
  readonly property var current: host && host.selectedSite !== "" ? host.siteNamed(host.selectedSite) : null

  function siteTool(id) {
    if (!current || !current.tools) return null
    for (var i = 0; i < current.tools.length; i++) {
      if (current.tools[i].id === id) return current.tools[i]
    }
    return null
  }

  Flickable {
    id: flick
    anchors.fill: parent
    contentWidth: width
    contentHeight: column.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    Column {
      id: column
      width: flick.width
      spacing: Style.space(8)

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!root.host || !root.phrases) return ""
          if (root.host.selectedSite === "") return root.phrases.t("card.forMachine")
          return root.phrases.t("card.forProject").arg(root.host.selectedSite)
        }
        font.pixelSize: Style.font.bodySmall
      }

      Button {
        visible: root.host && root.host.selectedSite !== ""
        text: root.phrases ? root.phrases.t("card.allTerminals") : ""
        bordered: true
        fontSize: Style.font.bodySmall
        onClicked: {
          root.host.scopeChosen = true
          root.host.selectedSite = ""
        }
      }

      PlainText {
        visible: root.current && root.current.phpWants !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.current && root.phrases ? root.phrases.t("card.phpWants").arg(root.current.phpWants) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.current && root.current.nvmrc !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.current && root.phrases ? root.phrases.t("card.nvmrc").arg(root.current.nvmrc) : ""
        font.pixelSize: Style.font.bodySmall
      }

      PlainText {
        visible: root.host && root.host.phpReady
        text: root.phrases ? root.phrases.t("php.settings") : ""
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }
      PlainText {
        visible: root.host && root.host.phpReady && root.host.phpini.memory !== ""
        text: root.phrases ? root.phrases.t("php.memory").arg(root.host.phpini.memory) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.host && root.host.phpReady && root.host.phpini.upload !== ""
        text: root.phrases ? root.phrases.t("php.upload").arg(root.host.phpini.upload) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.host && root.host.phpReady && root.host.phpini.post !== ""
        text: root.phrases ? root.phrases.t("php.post").arg(root.host.phpini.post) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.host && root.host.phpReady && root.host.phpini.ini !== ""
        width: parent.width
        elide: Text.ElideMiddle
        text: root.phrases ? root.phrases.t("php.ini").arg(root.host.phpini.ini) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.host && root.host.phpReady
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.phrases ? root.phrases.t("php.readonly") : ""
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.caption
      }

      Repeater {
        model: root.host ? root.host.languages.length : 0
        delegate: LanguageRow {
          required property int index
          width: column.width
          showRule: index > 0
          host: root.host
          strings: root.host.phrases
          toolId: root.host.languages[index].id
          fallbackLabel: root.host.languages[index].label
          fallbackRole: root.host.languages[index].role
          projectScope: root.host.selectedSite !== ""
          pinned: {
            var chosen = root.siteTool(root.host.languages[index].id)
            return chosen ? chosen.from === "project" : false
          }
          active: {
            var chosen = root.siteTool(root.host.languages[index].id)
            if (chosen && chosen.version !== "") return chosen.version
            return root.host.languages[index].active
          }
          source: {
            var chosen = root.siteTool(root.host.languages[index].id)
            if (!chosen) return root.host.languages[index].source
            return chosen.from === "project" ? "mise" : "global"
          }
          systemVersion: root.host.languages[index].system
          installed: root.host.languages[index].installed
          releases: root.host.releaseLists[root.host.languages[index].id] || []
        }
      }

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!root.host || !root.phrases) return ""
          if (root.host.selectedSite !== "") return root.phrases.t("card.projectHint")
          return root.phrases.t("card.installHint")
        }
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.caption
      }
    }
  }
}
