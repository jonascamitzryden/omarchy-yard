import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var host
  property var strings
  property string toolId: ""
  property string fallbackLabel: ""
  property string fallbackRole: ""
  property string active: ""
  property string source: "none"
  property string systemVersion: ""
  property var installed: []
  property var releases: []
  property bool showRule: false
  property bool showReleases: false
  property bool projectScope: false
  property bool pinned: false
  property bool compact: false

  spacing: Style.space(6)
  width: parent.width

  readonly property string displayName: {
    var key = "lang." + toolId
    var translated = strings ? strings.t(key) : ""
    if (translated && translated !== key) return translated
    return fallbackLabel !== "" ? fallbackLabel : toolId
  }
  readonly property string displayRole: {
    var key = "role." + toolId
    var translated = strings ? strings.t(key) : ""
    if (translated && translated !== key) return translated
    return fallbackRole
  }
  readonly property bool canSwitch: host && host.miseReady && !host.busy
  readonly property string versionHint: {
    var key = "hint." + toolId
    var translated = strings ? strings.t(key) : ""
    if (translated && translated !== key) return translated
    return strings ? strings.t("card.versionHint") : ""
  }

  function submitInstall() {
    if (!canSwitch) return
    if (!/^(latest|lts|[0-9]+(\.[0-9]+){0,3})$/.test(versionField.text)) return
    host.startUse(toolId, versionField.text)
    versionField.text = ""
  }

  Rectangle {
    visible: root.showRule
    width: parent.width
    height: Math.max(1, Style.space(1))
    color: Commons.Color.popups.border
  }

  Item {
    width: parent.width
    implicitHeight: title.implicitHeight

    PlainText {
      id: title
      text: root.displayName
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }
    PlainText {
      anchors.right: parent.right
      anchors.verticalCenter: title.verticalCenter
      text: root.displayRole
      color: Qt.darker(Commons.Color.popups.text, 1.35)
      font.pixelSize: Style.font.bodySmall
    }
  }

  Flow {
    width: parent.width
    spacing: Style.space(6)

    Button {
      visible: root.projectScope
      text: strings ? strings.t("card.sameAsGlobal") : ""
      bordered: true
      selected: !root.pinned
      enabled: root.canSwitch && root.pinned
      fontSize: Style.font.bodySmall
      onClicked: root.host.startSystem(root.toolId)
    }

    Button {
      visible: !root.projectScope && root.systemVersion !== ""
      text: strings ? strings.t("card.system").arg(root.systemVersion) : root.systemVersion
      bordered: true
      selected: root.source === "system"
      enabled: root.canSwitch && root.source !== "system"
      fontSize: Style.font.bodySmall
      onClicked: root.host.startSystem(root.toolId)
    }

    Repeater {
      model: root.installed
      delegate: Button {
        required property string modelData
        text: modelData
        bordered: true
        selected: root.source === "mise" && modelData === root.active
        enabled: root.canSwitch && !(root.source === "mise" && modelData === root.active)
        fontSize: Style.font.bodySmall
        onClicked: root.host.startUse(root.toolId, modelData)
      }
    }
  }

  PlainText {
    visible: root.installed.length === 0
    text: strings ? strings.t("card.noMiseVersions") : ""
    color: Qt.darker(Commons.Color.popups.text, 1.35)
    font.pixelSize: Style.font.bodySmall
  }

  Row {
    visible: root.host && root.host.miseReady && !root.compact
    width: parent.width
    spacing: Style.space(6)

    TextField {
      id: versionField
      width: Math.max(Style.space(80), parent.width - installButton.implicitWidth - parent.spacing)
      enabled: root.canSwitch
      placeholderText: root.versionHint
      validator: RegularExpressionValidator { regularExpression: /^(latest|lts|[0-9]+(\.[0-9]+){0,3})$/ }
      onAccepted: root.submitInstall()
    }

    Button {
      id: installButton
      text: strings ? strings.t("card.installUse") : ""
      bordered: true
      enabled: root.canSwitch && versionField.acceptableInput
      onClicked: root.submitInstall()
    }
  }

  Button {
    visible: root.host && root.host.miseReady && !root.showReleases && !root.compact
    text: strings ? strings.t("card.releases") : ""
    bordered: true
    fontSize: Style.font.bodySmall
    enabled: root.canSwitch
    onClicked: {
      root.showReleases = true
      if (root.releases.length === 0) root.host.startReleases(root.toolId)
    }
  }

  Flow {
    visible: root.showReleases && root.releases.length > 0 && !root.compact
    width: parent.width
    spacing: Style.space(6)

    Repeater {
      model: root.releases
      delegate: Button {
        required property string modelData
        text: modelData
        bordered: true
        enabled: root.canSwitch
        fontSize: Style.font.bodySmall
        onClicked: root.host.startUse(root.toolId, modelData)
      }
    }
  }

  PlainText {
    visible: root.showReleases && !root.compact && root.releases.length === 0 && !(root.host && root.host.busy)
    text: strings ? strings.t("card.noReleases") : ""
    color: Qt.darker(Commons.Color.popups.text, 1.35)
    font.pixelSize: Style.font.bodySmall
  }

  PlainText {
    visible: root.toolId === "php" && !root.compact
    width: parent.width
    text: strings ? strings.t("card.phpNote") : ""
    color: Qt.darker(Commons.Color.popups.text, 1.35)
    font.pixelSize: Style.font.bodySmall
    wrapMode: Text.WordWrap
  }
}
