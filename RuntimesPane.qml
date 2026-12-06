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
  readonly property var current: {
    if (!host || host.selectedSite === "") return null
    var site = host.siteNamed(host.selectedSite)
    if (!site || site.hidden === true || site.missing === true) return null
    return site
  }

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
      spacing: Style.space(12)

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!root.host || !root.phrases) return ""
          if (!root.current) return root.phrases.t("card.forMachine")
          return root.phrases.t("card.forProject").arg(root.current.name)
        }
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      Button {
        visible: root.host && root.host.selectedSite !== ""
        text: root.phrases ? root.phrases.t("card.allTerminals") : ""
        bordered: false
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
        visible: root.current && root.current.nodeWants !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.current && root.phrases ? root.phrases.t("card.nodeWants").arg(root.current.nodeWants) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: root.current && root.current.phpServing !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.current && root.phrases ? root.phrases.t("card.sitePhp").arg(root.current.phpServing) : ""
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
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!root.phrases || !root.host) return ""
          var version = root.host.phpini.version !== "" ? root.host.phpini.version : root.host.phpLabel
          return root.phrases.t("php.settingsFor").arg(version)
        }
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }
      TextField {
        id: memoryField
        visible: root.host && root.host.phpReady
        width: parent.width
        placeholderText: root.phrases ? root.phrases.t("php.memoryField") : ""
        font.pixelSize: Style.font.bodySmall
        validator: RegularExpressionValidator { regularExpression: /^(-1|[0-9]+[KMG]?)$/ }
      }
      TextField {
        id: uploadField
        visible: root.host && root.host.phpReady
        width: parent.width
        placeholderText: root.phrases ? root.phrases.t("php.uploadField") : ""
        font.pixelSize: Style.font.bodySmall
        validator: RegularExpressionValidator { regularExpression: /^(-1|[0-9]+[KMG]?)$/ }
      }
      Connections {
        target: root.host
        function onPhpiniChanged() {
          if (!memoryField.activeFocus) memoryField.text = root.host.phpini.memory
          if (!uploadField.activeFocus) uploadField.text = root.host.phpini.upload
        }
        Component.onCompleted: {
          if (!root.host) return
          memoryField.text = root.host.phpini.memory
          uploadField.text = root.host.phpini.upload
        }
      }
      Row {
        visible: root.host && root.host.phpReady
        spacing: Style.space(6)
        Button {
          text: root.phrases ? root.phrases.t("php.save") : ""
          bordered: true
          fontSize: Style.font.bodySmall
          enabled: root.host && !root.host.busy && memoryField.acceptableInput && uploadField.acceptableInput
          onClicked: root.host.savePhp(memoryField.text, uploadField.text)
        }
        Button {
          text: root.phrases ? root.phrases.t("php.open") : ""
          bordered: true
          fontSize: Style.font.bodySmall
          enabled: root.host && !root.host.busy && root.host.phpini.version !== ""
          onClicked: root.host.openPhpIni()
        }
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
          projectScope: root.current !== null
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
          if (root.current) return root.phrases.t("card.projectHint")
          return root.phrases.t("card.installHint")
        }
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.caption
      }
    }
  }
}
