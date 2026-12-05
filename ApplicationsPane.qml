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
  readonly property var current: {
    if (!host || !host.sites) return null
    return host.siteNamed(host.selectedSite)
  }

  function filterSites(wantFavorite) {
    var out = []
    var sites = host && host.sites ? host.sites : []
    for (var i = 0; i < sites.length; i++) {
      if (sites[i].favorite === wantFavorite) out.push(sites[i])
    }
    return out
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
    width: Math.round(root.width * 0.44)
    height: parent.height

    Flickable {
      id: listFlick
      anchors.fill: parent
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

        PlainText {
          text: root.phrases ? root.phrases.t("apps.title") : ""
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        PlainText {
          visible: root.host && root.host.sites.length === 0
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.empty") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        PlainText {
          visible: root.favoriteSites.length > 0
          text: root.phrases ? root.phrases.t("apps.favorites") : ""
          font.pixelSize: Style.font.bodySmall
          font.bold: true
          color: Qt.darker(Commons.Color.popups.text, 1.2)
        }

        Repeater {
          model: root.favoriteSites
          delegate: SiteRow { pane: root; rowWidth: listColumn.width }
        }

        PlainText {
          visible: root.otherSites.length > 0
          text: root.phrases ? root.phrases.t("apps.ungrouped") : ""
          font.pixelSize: Style.font.bodySmall
          font.bold: true
          color: Qt.darker(Commons.Color.popups.text, 1.2)
        }

        Repeater {
          model: root.otherSites
          delegate: SiteRow { pane: root; rowWidth: listColumn.width }
        }
      }
    }
  }

  Item {
    anchors.left: listPane.right
    anchors.leftMargin: Style.space(12)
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
        spacing: Style.space(8)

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
          visible: root.current !== null && root.current.park !== ""
          width: parent.width
          text: root.current && root.phrases
                ? root.phrases.t("apps.path").arg(root.current.park).arg(root.current.name) : ""
          elide: Text.ElideMiddle
          color: Qt.darker(Commons.Color.popups.text, 1.25)
          font.pixelSize: Style.font.bodySmall
        }

        Button {
          visible: root.current !== null && root.current.port >= 8100
          text: root.current && root.phrases ? root.phrases.t("apps.url").arg(String(root.current.port)) : ""
          bordered: true
          fontSize: Style.font.bodySmall
          enabled: root.host && !root.host.busy
          onClicked: root.host.startOpen("browser")
        }

        PlainText {
          visible: root.current !== null && root.current.port === 0
          text: root.phrases ? root.phrases.t("apps.notRunning") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        Button {
          visible: root.current !== null
          text: root.current && root.current.favorite
                ? (root.phrases ? root.phrases.t("apps.unstar") : "")
                : (root.phrases ? root.phrases.t("apps.star") : "")
          bordered: true
          selected: root.current && root.current.favorite
          fontSize: Style.font.bodySmall
          enabled: root.host && !root.host.busy
          onClicked: root.host.startStar()
        }

        PlainText {
          visible: root.current !== null
          text: root.phrases ? root.phrases.t("apps.actions") : ""
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }

        Grid {
          id: actions
          visible: root.current !== null
          width: parent.width
          columns: 2
          columnSpacing: Style.space(6)
          rowSpacing: Style.space(6)

          Button {
            width: (actions.width - actions.columnSpacing) / 2
            text: root.phrases ? root.phrases.t("apps.browser") : ""
            bordered: true
            enabled: root.host && !root.host.busy && root.current && root.current.hasArtisan
            onClicked: root.host.startOpen("browser")
          }
          Button {
            width: (actions.width - actions.columnSpacing) / 2
            text: root.phrases ? root.phrases.t("apps.editor") : ""
            bordered: true
            enabled: root.host && !root.host.busy && root.current
            onClicked: root.host.startOpen("editor")
          }
          Button {
            width: (actions.width - actions.columnSpacing) / 2
            text: root.phrases ? root.phrases.t("apps.terminal") : ""
            bordered: true
            enabled: root.host && !root.host.busy && root.current
            onClicked: root.host.startOpen("terminal")
          }
          Button {
            width: (actions.width - actions.columnSpacing) / 2
            text: root.phrases ? root.phrases.t("apps.folder") : ""
            bordered: true
            enabled: root.host && !root.host.busy && root.current
            onClicked: root.host.startOpen("folder")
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
          visible: root.current !== null
          text: root.phrases ? root.phrases.t("apps.environment") : ""
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }

        Repeater {
          model: root.current ? ["php", "node"] : []
          delegate: LanguageRow {
            required property string modelData
            width: detailColumn.width
            compact: true
            showRule: modelData === "node"
            host: root.host
            strings: root.host.phrases
            toolId: modelData
            projectScope: true
            fallbackLabel: {
              var lang = root.language(modelData)
              return lang ? lang.label : ""
            }
            fallbackRole: {
              var lang = root.language(modelData)
              return lang ? lang.role : ""
            }
            pinned: {
              var chosen = root.siteTool(modelData)
              return chosen ? chosen.from === "project" : false
            }
            active: {
              var chosen = root.siteTool(modelData)
              if (chosen && chosen.version !== "") return chosen.version
              var lang = root.language(modelData)
              return lang ? lang.active : ""
            }
            source: {
              var chosen = root.siteTool(modelData)
              var lang = root.language(modelData)
              if (!chosen) return lang ? lang.source : "none"
              return chosen.from === "project" ? "mise" : "global"
            }
            systemVersion: {
              var lang = root.language(modelData)
              return lang ? lang.system : ""
            }
            installed: {
              var lang = root.language(modelData)
              return lang ? lang.installed : []
            }
            releases: []
          }
        }

        PlainText {
          visible: root.current !== null
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.moreVersions") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.caption
        }
        PlainText {
          visible: root.current !== null
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("apps.localhost") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  component SiteRow: Item {
    id: row
    required property var modelData
    required property var pane
    required property real rowWidth
    width: rowWidth
    height: Style.space(46)

    readonly property bool chosen: pane.host && pane.host.selectedSite === modelData.name

    Rectangle {
      anchors.fill: parent
      radius: Style.cornerRadius
      color: row.chosen ? Commons.Color.menu.selectedBackground : "transparent"
    }

    Row {
      id: rowBody
      anchors.fill: parent
      anchors.leftMargin: Style.space(6)
      anchors.rightMargin: Style.space(6)
      spacing: Style.space(8)

      Rectangle {
        width: Style.space(28)
        height: Style.space(28)
        radius: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.alpha(Commons.Color.accent, 0.18)

        PlainText {
          anchors.centerIn: parent
          text: pane.letter(row.modelData ? row.modelData.name : "")
          font.bold: true
          font.pixelSize: Style.font.bodySmall
          color: row.chosen ? Commons.Color.menu.selectedText : Commons.Color.popups.text
        }
      }

      Column {
        width: rowBody.width - Style.space(36)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.space(1)

        PlainText {
          width: parent.width
          text: row.modelData ? row.modelData.name : ""
          elide: Text.ElideRight
          font.pixelSize: Style.font.bodySmall
          font.bold: row.chosen
          color: row.chosen ? Commons.Color.menu.selectedText : Commons.Color.popups.text
        }
        PlainText {
          width: parent.width
          text: row.modelData && row.modelData.park !== "" && pane.phrases
                ? pane.phrases.t("apps.path").arg(row.modelData.park).arg(row.modelData.name) : ""
          elide: Text.ElideMiddle
          font.pixelSize: Style.font.caption
          color: Qt.darker(Commons.Color.popups.text, 1.35)
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      onClicked: pane.choose(row.modelData.name)
    }
  }
}
