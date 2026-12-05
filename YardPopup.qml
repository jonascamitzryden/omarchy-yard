import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PopupCard {
  id: popup
  contentWidth: popup.fittedContentWidth(Style.space(380))
  contentHeight: popup.fittedContentHeight(Math.min(layout.implicitHeight, Style.space(520)), Style.space(560))

  function siteTool(toolId) {
    if (!popup.owner || popup.owner.selectedSite === "") return null
    var site = popup.owner.siteNamed(popup.owner.selectedSite)
    if (!site || !site.tools) return null
    for (var i = 0; i < site.tools.length; i++) {
      if (site.tools[i].id === toolId) return site.tools[i]
    }
    return null
  }

  function selectedMeta() {
    if (!popup.owner || popup.owner.selectedSite === "") return null
    return popup.owner.siteNamed(popup.owner.selectedSite)
  }

  Flickable {
    id: flick
    width: parent.width
    height: Math.min(layout.implicitHeight, Style.space(520))
    contentWidth: width
    contentHeight: layout.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: contentHeight > height
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    Column {
      id: layout
      width: flick.width
      spacing: Style.space(8)

      PlainText {
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.title") : ""
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
      PlainText {
        width: parent.width
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.subtitle") : ""
        wrapMode: Text.WordWrap
        color: Qt.darker(Commons.Color.popups.text, 1.25)
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.owner && popup.owner.busyLine !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner ? popup.owner.busyLine : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.owner && popup.owner.notice !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner ? popup.owner.notice : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.owner && popup.owner.trouble !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner ? popup.owner.trouble : ""
        color: Commons.Color.urgent
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.owner && popup.owner.statusReady && !popup.owner.miseReady
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.miseMissing") : ""
        color: Commons.Color.urgent
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: !popup.owner || !popup.owner.statusReady
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.reading") : ""
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.bodySmall
      }

      PlainText {
        visible: popup.owner && popup.owner.sites.length > 0
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.projects") : ""
        font.pixelSize: Style.font.bodySmall
        font.bold: true
      }

      Flow {
        visible: popup.owner && popup.owner.sites.length > 0
        width: parent.width
        spacing: Style.space(6)

        Button {
          text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.allTerminals") : ""
          bordered: true
          selected: popup.owner && popup.owner.selectedSite === ""
          fontSize: Style.font.bodySmall
          onClicked: if (popup.owner) popup.owner.selectedSite = ""
        }

        Repeater {
          model: popup.owner ? popup.owner.sites.length : 0
          delegate: Button {
            required property int index
            text: popup.owner.sites[index].name
            bordered: true
            selected: popup.owner.selectedSite === popup.owner.sites[index].name
            fontSize: Style.font.bodySmall
            onClicked: popup.owner.selectedSite = popup.owner.sites[index].name
          }
        }
      }

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!popup.owner || !popup.owner.phrases) return ""
          if (popup.owner.selectedSite === "") return popup.owner.phrases.t("card.forMachine")
          return popup.owner.phrases.t("card.forProject").arg(popup.owner.selectedSite)
        }
        color: Qt.darker(Commons.Color.popups.text, 1.25)
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.selectedMeta() && popup.selectedMeta().phpWants !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner && popup.owner.phrases && popup.selectedMeta()
              ? popup.owner.phrases.t("card.phpWants").arg(popup.selectedMeta().phpWants) : ""
        font.pixelSize: Style.font.bodySmall
      }
      PlainText {
        visible: popup.selectedMeta() && popup.selectedMeta().nvmrc !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner && popup.owner.phrases && popup.selectedMeta()
              ? popup.owner.phrases.t("card.nvmrc").arg(popup.selectedMeta().nvmrc) : ""
        font.pixelSize: Style.font.bodySmall
      }

      Repeater {
        model: popup.owner ? popup.owner.languages.length : 0
        delegate: LanguageRow {
          required property int index
          width: layout.width
          showRule: index > 0
          host: popup.owner
          strings: popup.owner.phrases
          toolId: popup.owner.languages[index].id
          fallbackLabel: popup.owner.languages[index].label
          fallbackRole: popup.owner.languages[index].role
          projectScope: popup.owner.selectedSite !== ""
          pinned: {
            var chosen = popup.siteTool(popup.owner.languages[index].id)
            return chosen ? chosen.from === "project" : false
          }
          active: {
            var chosen = popup.siteTool(popup.owner.languages[index].id)
            if (chosen && chosen.version !== "") return chosen.version
            return popup.owner.languages[index].active
          }
          source: {
            var chosen = popup.siteTool(popup.owner.languages[index].id)
            if (!chosen) return popup.owner.languages[index].source
            return chosen.from === "project" ? "mise" : "global"
          }
          systemVersion: popup.owner.languages[index].system
          installed: popup.owner.languages[index].installed
          releases: popup.owner.releaseLists[popup.owner.languages[index].id] || []
        }
      }

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!popup.owner || !popup.owner.phrases) return ""
          if (popup.owner.selectedSite !== "") return popup.owner.phrases.t("card.projectHint")
          return popup.owner.phrases.t("card.installHint")
        }
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.caption
      }
    }
  }
}
