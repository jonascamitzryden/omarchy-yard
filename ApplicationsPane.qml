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
  readonly property var favoriteSites: filterSites(true)
  readonly property var otherSites: filterSites(false)
  readonly property var hiddenSites: hiddenList()
  readonly property var current: {
    if (!host || !host.sites) return null
    return host.siteNamed(host.selectedSite)
  }
  readonly property bool currentVisible: current !== null && current.hidden !== true && current.missing !== true
  readonly property bool needsSetup: siteNeedsSetup(current)
  property bool nameTouched: false
  property bool addOpen: false

  function filterSites(wantFavorite) {
    var out = []
    var sites = host && host.sites ? host.sites : []
    for (var i = 0; i < sites.length; i++) {
      if (sites[i].hidden === true) continue
      if (sites[i].favorite === wantFavorite) out.push(sites[i])
    }
    return out
  }

  function hiddenList() {
    var out = []
    var sites = host && host.sites ? host.sites : []
    for (var i = 0; i < sites.length; i++) {
      if (sites[i].hidden === true) out.push(sites[i])
    }
    return out
  }

  function suggestName(path) {
    var text = String(path || "")
    if (text.indexOf("..") >= 0) return ""
    var parts = text.split("/")
    var last = parts.length > 0 ? parts[parts.length - 1] : ""
    if (!host || host.cleanName(last) !== last || last === "") return ""
    return last
  }

  function composerLine(site) {
    if (!site || !phrases || site.setupComposer !== "composer install") return ""
    var name = site.setupPackage || ""
    var count = site.setupMissing || 0
    if (name !== "" && count === 1) return phrases.t("apps.composerOne").arg(name)
    if (name !== "" && count > 1) return phrases.t("apps.composerMany").arg(String(count)).arg(name)
    return phrases.t("apps.composerInstall")
  }

  function siteNeedsSetup(site) {
    if (!site || site.hidden === true || site.missing === true) return false
    return composerLine(site) !== ""
        || site.setupNpm === "npm install"
        || site.setupBuild === "npm run build"
  }

  function pathLine(site) {
    if (!site || !phrases) return ""
    if (site.path && site.path !== "") return String(site.path)
    var leaf = site.folder && site.folder !== "" ? site.folder : site.name
    if (site.park && site.park !== "") return phrases.t("apps.path").arg(site.park).arg(leaf)
    return ""
  }

  function submitAdd() {
    if (!host) return
    var name = nameField.text
    if (name === "") name = suggestName(pathField.text)
    host.startLink(name, pathField.text)
    if (host.busy) {
      nameField.text = ""
      pathField.text = ""
      nameTouched = false
      addOpen = false
    }
  }

  function letter(name) {
    var text = String(name || "")
    return text.length > 0 ? text.charAt(0).toUpperCase() : ""
  }

  function language(id) {
    if (!host || !host.languages) return null
    for (var i = 0; i < host.languages.length; i++) {
      if (host.languages[i].id === id) return host.languages[i]
    }
    return null
  }

  function siteTool(id) {
    if (!current || !current.tools) return null
    for (var i = 0; i < current.tools.length; i++) {
      if (current.tools[i].id === id) return current.tools[i]
    }
    return null
  }

  function choose(name) {
    if (!host) return
    host.scopeChosen = true
    host.selectedSite = name
  }

  Item {
    id: listPane
    width: Math.round(root.width * 0.4)
    height: parent.height

    Flickable {
      id: listFlick
      anchors.fill: parent
      anchors.rightMargin: Style.space(8)
      contentWidth: width
      contentHeight: listColumn.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height
      ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

      Column {
        id: listColumn
        width: listFlick.width
        spacing: Style.space(4)

        Button {
          text: root.phrases ? root.phrases.t("apps.add") : ""
          bordered: false
          selected: root.addOpen
          fontSize: Style.font.bodySmall
          enabled: root.host && !root.host.busy
          onClicked: root.addOpen = !root.addOpen
        }

        Column {
          id: addForm
          visible: root.addOpen
          width: parent.width
          spacing: Style.space(6)

          TextField {
            id: nameField
            width: parent.width
            placeholderText: root.phrases ? root.phrases.t("apps.addName") : ""
            font.pixelSize: Style.font.bodySmall
            onTextEdited: root.nameTouched = true
          }

          TextField {
            id: pathField
            width: parent.width
            placeholderText: root.phrases ? root.phrases.t("apps.addPath") : ""
            font.pixelSize: Style.font.bodySmall
            onTextEdited: {
              if (!root.nameTouched) nameField.text = root.suggestName(pathField.text)
            }
            onAccepted: root.submitAdd()
          }

          Button {
            text: root.phrases ? root.phrases.t("apps.addButton") : ""
            bordered: false
            selected: true
            fontSize: Style.font.bodySmall
            enabled: root.host && !root.host.busy
            onClicked: root.submitAdd()
          }
        }

        PlainText {
          visible: root.host && root.host.sites.length === 0
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.empty") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        SiteGroup {
          title: root.phrases ? root.phrases.t("apps.favorites") : ""
          sites: root.favoriteSites
          pane: root
          rowWidth: listColumn.width
        }
        SiteGroup {
          title: root.phrases ? root.phrases.t("apps.ungrouped") : ""
          sites: root.otherSites
          pane: root
          rowWidth: listColumn.width
        }
        SiteGroup {
          title: root.phrases ? root.phrases.t("apps.hiddenGroup") : ""
          sites: root.hiddenSites
          pane: root
          rowWidth: listColumn.width
        }
      }
    }
  }

  Rectangle {
    id: split
    anchors.left: listPane.right
    width: 1
    height: parent.height
    color: Qt.alpha(Commons.Color.popups.text, 0.12)
  }

  Item {
    anchors.left: split.right
    anchors.leftMargin: Style.space(16)
    anchors.right: parent.right
    height: parent.height

    Flickable {
      id: detailFlick
      anchors.fill: parent
      contentWidth: width
      contentHeight: detailColumn.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      flickableDirection: Flickable.VerticalFlick
      interactive: contentHeight > height
      ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

      Column {
        id: detailColumn
        width: detailFlick.width
        spacing: Style.space(10)

        PlainText {
          visible: !root.current
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.choose") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.25)
          font.pixelSize: Style.font.body
        }

        PlainText {
          visible: root.current !== null
          width: parent.width
          text: root.current ? root.current.name : ""
          elide: Text.ElideRight
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        PlainText {
          visible: root.pathLine(root.current) !== ""
          width: parent.width
          text: root.pathLine(root.current)
          elide: Text.ElideMiddle
          color: Qt.darker(Commons.Color.popups.text, 1.25)
          font.pixelSize: Style.font.caption
        }

        Row {
          id: addressRow
          visible: root.currentVisible && root.current.hasFront === true
          spacing: Style.space(8)

          Button {
            id: addressButton
            text: root.current && root.phrases ? root.phrases.t("apps.url").arg(root.current.name) : ""
            bordered: false
            fontSize: Style.font.bodySmall
            enabled: root.host && !root.host.busy
            onClicked: root.host.startOpen("browser")
          }

          Item {
            visible: root.currentVisible && root.current.port === 0
            width: visible ? notRunningLabel.implicitWidth : 0
            height: addressButton.implicitHeight

            PlainText {
              id: notRunningLabel
              anchors.verticalCenter: parent.verticalCenter
              text: root.phrases ? root.phrases.t("apps.notRunning") : ""
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.pixelSize: Style.font.caption
            }
          }
        }

        PlainText {
          visible: root.current && root.current.missing === true
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.missing") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        PlainText {
          visible: root.currentVisible && root.current.hasFront !== true
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.noFront") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        Row {
          visible: root.current !== null
          spacing: Style.space(2)

          Button {
            id: favoriteButton
            visible: root.current !== null && root.current.missing !== true
            width: visible ? implicitWidth : 0
            text: root.current && root.current.favorite
                  ? (root.phrases ? root.phrases.t("apps.unstar") : "")
                  : (root.phrases ? root.phrases.t("apps.star") : "")
            bordered: false
            selected: root.current && root.current.favorite
            fontSize: Style.font.bodySmall
            enabled: root.host && !root.host.busy
            onClicked: root.host.startStar()
          }
          Button {
            id: hideButton
            visible: root.current && (root.current.hidden === true || root.current.missing !== true)
            width: visible ? implicitWidth : 0
            text: root.current && root.current.hidden
                  ? (root.phrases ? root.phrases.t("apps.show") : "")
                  : (root.phrases ? root.phrases.t("apps.hide") : "")
            bordered: false
            fontSize: Style.font.bodySmall
            enabled: root.host && !root.host.busy
            onClicked: root.current && root.current.hidden ? root.host.startShow() : root.host.startHide()
          }
          Button {
            id: unlinkButton
            visible: root.current && root.current.linked === true
            width: visible ? implicitWidth : 0
            text: root.phrases ? root.phrases.t("apps.unlink") : ""
            bordered: false
            fontSize: Style.font.bodySmall
            enabled: root.host && !root.host.busy
            onClicked: root.host.startUnlink()
          }
        }

        Rectangle {
          visible: root.needsSetup
          width: parent.width
          radius: Style.cornerRadius
          color: Qt.alpha(Commons.Color.accent, 0.12)
          implicitHeight: setupColumn.implicitHeight + Style.space(20)
          height: implicitHeight

          Column {
            id: setupColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: Style.space(12)
            anchors.rightMargin: Style.space(12)
            anchors.topMargin: Style.space(10)
            spacing: Style.space(4)

            PlainText {
              text: root.phrases ? root.phrases.t("apps.setup") : ""
              font.pixelSize: Style.font.bodySmall
              font.bold: true
            }
            PlainText {
              visible: root.currentVisible && root.composerLine(root.current) !== ""
              width: parent.width
              wrapMode: Text.WordWrap
              text: root.composerLine(root.current)
              font.pixelSize: Style.font.bodySmall
            }
            PlainText {
              visible: root.currentVisible && root.current.setupNpm === "npm install"
              width: parent.width
              wrapMode: Text.WordWrap
              text: root.phrases ? root.phrases.t("apps.npmInstall") : ""
              font.pixelSize: Style.font.bodySmall
            }
            PlainText {
              visible: root.currentVisible && root.current.setupBuild === "npm run build"
              width: parent.width
              wrapMode: Text.WordWrap
              text: root.phrases ? root.phrases.t("apps.npmBuild") : ""
              font.pixelSize: Style.font.bodySmall
            }
          }
        }

        Row {
          visible: root.currentVisible
          spacing: Style.space(2)

          Button {
            text: root.phrases ? root.phrases.t("apps.browser") : ""
            bordered: false
            selected: true
            enabled: root.host && !root.host.busy && root.current && root.current.hasFront === true
            fontSize: Style.font.bodySmall
            onClicked: root.host.startOpen("browser")
          }
          Button {
            text: root.phrases ? root.phrases.t("apps.editor") : ""
            bordered: false
            enabled: root.host && !root.host.busy && root.current
            fontSize: Style.font.bodySmall
            onClicked: root.host.startOpen("editor")
          }
          Button {
            text: root.phrases ? root.phrases.t("apps.terminal") : ""
            bordered: false
            enabled: root.host && !root.host.busy && root.current
            fontSize: Style.font.bodySmall
            onClicked: root.host.startOpen("terminal")
          }
          Button {
            text: root.phrases ? root.phrases.t("apps.folder") : ""
            bordered: false
            enabled: root.host && !root.host.busy && root.current
            fontSize: Style.font.bodySmall
            onClicked: root.host.startOpen("folder")
          }
        }

        CompactLang {
          toolId: "php"
          pane: root
          rowWidth: detailColumn.width
        }
        CompactLang {
          toolId: "node"
          pane: root
          rowWidth: detailColumn.width
        }
      }
    }
  }

  component SiteGroup: Column {
    id: group
    required property string title
    required property var sites
    required property var pane
    required property real rowWidth
    width: rowWidth
    visible: sites.length > 0
    spacing: Style.space(2)

    Item {
      width: 1
      height: Style.space(10)
    }

    PlainText {
      text: group.title
      font.pixelSize: Style.font.caption
      color: Qt.darker(Commons.Color.popups.text, 1.35)
    }

    Repeater {
      model: group.sites
      delegate: SiteRow { pane: group.pane; rowWidth: group.rowWidth }
    }
  }

  component SiteRow: Item {
    id: row
    required property var modelData
    required property var pane
    required property real rowWidth
    width: rowWidth
    height: Style.space(52)

    readonly property bool chosen: pane.host && pane.host.selectedSite === modelData.name
    readonly property bool showSetup: pane.siteNeedsSetup(modelData)
    opacity: modelData && modelData.hidden === true ? 0.55 : 1

    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius
      color: row.chosen
            ? Commons.Color.menu.selectedBackground
            : (rowHit.containsMouse ? Qt.alpha(Commons.Color.popups.text, 0.06) : "transparent")
    }

    Rectangle {
      id: mark
      x: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(28)
      height: Style.space(28)
      radius: Style.space(8)
      color: Qt.alpha(Commons.Color.accent, 0.18)

      PlainText {
        anchors.centerIn: parent
        text: pane.letter(row.modelData ? row.modelData.name : "")
        font.bold: true
        font.pixelSize: Style.font.bodySmall
        color: row.chosen ? Commons.Color.menu.selectedText : Commons.Color.popups.text
      }
    }

    PlainText {
      id: setupMark
      visible: row.showSetup
      anchors.right: parent.right
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: pane.phrases ? pane.phrases.t("apps.setup") : ""
      color: Commons.Color.accent
      font.pixelSize: Style.font.caption
    }

    Column {
      anchors.left: mark.right
      anchors.leftMargin: Style.space(8)
      anchors.right: row.showSetup ? setupMark.left : parent.right
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(1)

      PlainText {
        width: parent.width
        text: row.modelData ? row.modelData.name : ""
        elide: Text.ElideRight
        font.pixelSize: Style.font.body
        font.bold: row.chosen
        color: row.chosen ? Commons.Color.menu.selectedText : Commons.Color.popups.text
      }
      PlainText {
        width: parent.width
        text: pane.pathLine(row.modelData)
        elide: Text.ElideMiddle
        font.pixelSize: Style.font.caption
        color: Qt.darker(Commons.Color.popups.text, 1.35)
      }
    }

    MouseArea {
      id: rowHit
      anchors.fill: parent
      hoverEnabled: true
      onClicked: pane.choose(row.modelData.name)
    }
  }

  component CompactLang: Column {
    id: langBlock
    required property string toolId
    required property var pane
    required property real rowWidth
    visible: pane.currentVisible
    width: rowWidth
    spacing: Style.space(4)

    LanguageRow {
      width: langBlock.width
      compact: true
      showRule: langBlock.toolId === "node"
      host: langBlock.pane.host
      strings: langBlock.pane.host ? langBlock.pane.host.phrases : null
      toolId: langBlock.toolId
      projectScope: true
      releases: []
      fallbackLabel: {
        var lang = langBlock.pane.language(langBlock.toolId)
        return lang ? lang.label : ""
      }
      fallbackRole: {
        var lang = langBlock.pane.language(langBlock.toolId)
        return lang ? lang.role : ""
      }
      pinned: {
        var chosen = langBlock.pane.siteTool(langBlock.toolId)
        return chosen ? chosen.from === "project" : false
      }
      active: {
        var chosen = langBlock.pane.siteTool(langBlock.toolId)
        if (chosen && chosen.version !== "") return chosen.version
        var lang = langBlock.pane.language(langBlock.toolId)
        return lang ? lang.active : ""
      }
      source: {
        var chosen = langBlock.pane.siteTool(langBlock.toolId)
        var lang = langBlock.pane.language(langBlock.toolId)
        if (!chosen) return lang ? lang.source : "none"
        return chosen.from === "project" ? "mise" : "global"
      }
      systemVersion: {
        var lang = langBlock.pane.language(langBlock.toolId)
        return lang ? lang.system : ""
      }
      installed: {
        var lang = langBlock.pane.language(langBlock.toolId)
        return lang ? lang.installed : []
      }
    }

    PlainText {
      visible: langBlock.toolId === "php" && langBlock.pane.currentVisible && langBlock.pane.current.phpWants !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: langBlock.pane.current && langBlock.pane.phrases ? langBlock.pane.phrases.t("card.phpWants").arg(langBlock.pane.current.phpWants) : ""
      color: Qt.darker(Commons.Color.popups.text, 1.35)
      font.pixelSize: Style.font.caption
    }
    PlainText {
      visible: langBlock.toolId === "php" && langBlock.pane.currentVisible && langBlock.pane.current.phpServing !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: langBlock.pane.current && langBlock.pane.phrases ? langBlock.pane.phrases.t("card.sitePhp").arg(langBlock.pane.current.phpServing) : ""
      color: Qt.darker(Commons.Color.popups.text, 1.35)
      font.pixelSize: Style.font.caption
    }
    PlainText {
      visible: langBlock.toolId === "node" && langBlock.pane.currentVisible && langBlock.pane.current.nodeWants !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: langBlock.pane.current && langBlock.pane.phrases ? langBlock.pane.phrases.t("card.nodeWants").arg(langBlock.pane.current.nodeWants) : ""
      color: Qt.darker(Commons.Color.popups.text, 1.35)
      font.pixelSize: Style.font.caption
    }
    PlainText {
      visible: langBlock.toolId === "node" && langBlock.pane.currentVisible && langBlock.pane.current.nvmrc !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: langBlock.pane.current && langBlock.pane.phrases ? langBlock.pane.phrases.t("card.nvmrc").arg(langBlock.pane.current.nvmrc) : ""
      color: Qt.darker(Commons.Color.popups.text, 1.35)
      font.pixelSize: Style.font.caption
    }
  }
}
