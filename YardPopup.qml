import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

PopupCard {
  id: popup
  contentWidth: popup.fittedContentWidth(Style.space(380))
  contentHeight: popup.fittedContentHeight(Math.min(layout.implicitHeight, Style.space(520)), Style.space(560))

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
          active: popup.owner.languages[index].active
          source: popup.owner.languages[index].source
          systemVersion: popup.owner.languages[index].system
          installed: popup.owner.languages[index].installed
          releases: popup.owner.releaseLists[popup.owner.languages[index].id] || []
        }
      }

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: popup.owner && popup.owner.phrases ? popup.owner.phrases.t("card.installHint") : ""
        color: Qt.darker(Commons.Color.popups.text, 1.35)
        font.pixelSize: Style.font.caption
      }
    }
  }
}
