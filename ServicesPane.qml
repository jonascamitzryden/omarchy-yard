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
  readonly property var groupOrder: ["mail", "broadcast", "cache", "database", "search"]
  readonly property var current: {
    if (!host || !host.services) return null
    for (var i = 0; i < host.services.length; i++) {
      if (host.services[i].id === host.selectedService) return host.services[i]
    }
    return null
  }

  function servicesIn(group) {
    var out = []
    var list = host && host.services ? host.services : []
    for (var i = 0; i < list.length; i++) {
      if (list[i].group === group) out.push(list[i])
    }
    return out
  }

  function groupLabel(group) {
    if (!phrases) return group
    var key = "svc.group." + group
    var translated = phrases.t(key)
    return translated && translated !== key ? translated : group
  }

  function serviceLabel(id) {
    if (!phrases) return id
    var key = "svc.name." + id
    var translated = phrases.t(key)
    return translated && translated !== key ? translated : id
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

        PlainText {
          visible: root.host && !root.host.servicesReady
          text: root.phrases ? root.phrases.t("card.reading") : ""
          color: Qt.darker(Commons.Color.popups.text, 1.35)
          font.pixelSize: Style.font.bodySmall
        }

        Repeater {
          model: root.groupOrder
          delegate: Column {
            required property string modelData
            width: listColumn.width
            spacing: Style.space(2)
            visible: root.servicesIn(modelData).length > 0

            Item {
              width: 1
              height: Style.space(10)
            }

            PlainText {
              text: root.groupLabel(modelData)
              font.pixelSize: Style.font.caption
              color: Qt.darker(Commons.Color.popups.text, 1.35)
            }

            Repeater {
              model: root.servicesIn(modelData)
              delegate: Item {
                id: serviceRow
                required property var modelData
                width: parent.width
                height: Style.space(52)

                readonly property bool chosen: root.host && root.host.selectedService === modelData.id

                Rectangle {
                  anchors.fill: parent
                  radius: Style.cornerRadius
                  color: serviceRow.chosen
                        ? Commons.Color.menu.selectedBackground
                        : (serviceHit.containsMouse ? Qt.alpha(Commons.Color.popups.text, 0.06) : "transparent")
                }

                Rectangle {
                  x: Style.space(10)
                  anchors.verticalCenter: parent.verticalCenter
                  width: Style.space(8)
                  height: Style.space(8)
                  radius: width / 2
                  color: serviceRow.modelData.running ? Commons.Color.accent : Commons.Color.muted
                }

                PlainText {
                  x: Style.space(28)
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - Style.space(120)
                  text: root.serviceLabel(serviceRow.modelData.id)
                  elide: Text.ElideRight
                  font.pixelSize: Style.font.body
                  font.bold: serviceRow.chosen
                  color: serviceRow.chosen ? Commons.Color.menu.selectedText : Commons.Color.popups.text
                }

                PlainText {
                  visible: !(serviceRow.modelData.running && serviceRow.modelData.controllable)
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  text: {
                    var item = serviceRow.modelData
                    if (!root.phrases) return ""
                    if (item.running) return root.phrases.t("svc.running")
                    if (item.installed) return root.phrases.t("svc.stopped")
                    return root.phrases.t("svc.notInstalled")
                  }
                  color: Qt.darker(Commons.Color.popups.text, 1.35)
                  font.pixelSize: Style.font.caption
                }

                Button {
                  visible: serviceRow.modelData.running && serviceRow.modelData.controllable
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(4)
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.phrases ? root.phrases.t("svc.stop") : ""
                  bordered: false
                  fontSize: Style.font.caption
                  enabled: root.host && !root.host.busy
                  onClicked: root.host.startService("stop", serviceRow.modelData.id)
                }

                MouseArea {
                  id: serviceHit
                  anchors.fill: parent
                  z: -1
                  hoverEnabled: true
                  onClicked: if (root.host) root.host.selectedService = serviceRow.modelData.id
                }
              }
            }
          }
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
          visible: root.current !== null
          text: root.current ? root.serviceLabel(root.current.id) : ""
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }

        PlainText {
          visible: root.current !== null
          text: {
            if (!root.current || !root.phrases) return ""
            if (root.current.running) return root.phrases.t("svc.running")
            if (root.current.installed) return root.phrases.t("svc.stopped")
            return root.phrases.t("svc.notInstalled")
          }
          color: root.current && root.current.running ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.25)
          font.pixelSize: Style.font.bodySmall
        }

        PlainText {
          visible: root.current && root.current.version !== ""
          text: root.current && root.phrases ? root.phrases.t("svc.version").arg(root.current.version) : ""
          font.pixelSize: Style.font.bodySmall
        }
        PlainText {
          visible: root.current && root.current.port > 0
          text: root.current && root.phrases ? root.phrases.t("svc.port").arg(String(root.current.port)) : ""
          font.pixelSize: Style.font.bodySmall
        }
        PlainText {
          visible: root.current && root.current.extraPort > 0
          text: root.current && root.phrases ? root.phrases.t("svc.smtp").arg(String(root.current.extraPort)) : ""
          font.pixelSize: Style.font.bodySmall
        }
        PlainText {
          visible: root.current && root.current.autostart
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.phrases ? root.phrases.t("svc.autostart") : ""
          font.pixelSize: Style.font.bodySmall
        }

        Row {
          spacing: Style.space(6)
          visible: root.current && root.current.controllable && root.current.installed

          Button {
            text: root.current && root.current.running
                  ? (root.phrases ? root.phrases.t("svc.stop") : "")
                  : (root.phrases ? root.phrases.t("svc.start") : "")
            bordered: false
            selected: true
            enabled: root.host && !root.host.busy
            onClicked: {
              if (!root.current) return
              root.host.startService(root.current.running ? "stop" : "start", root.current.id)
            }
          }
          Button {
            visible: root.current && root.current.id === "mailpit" && root.current.running
            text: root.phrases ? root.phrases.t("svc.open") : ""
            bordered: false
            enabled: root.host && !root.host.busy
            onClicked: root.host.startService("open", "mailpit")
          }
        }

        PlainText {
          visible: root.current && root.current.id === "mailpit" && root.current.installed
          text: root.phrases ? root.phrases.t("svc.envTitle") : ""
          font.pixelSize: Style.font.bodySmall
          font.bold: true
        }

        Rectangle {
          visible: root.current && root.current.id === "mailpit" && root.current.installed
          width: parent.width
          height: envText.implicitHeight + Style.space(16)
          radius: Style.cornerRadius
          color: Qt.alpha(Commons.Color.popups.text, 0.06)
          border.color: Commons.Color.popups.border
          border.width: Math.max(1, Style.space(1))

          PlainText {
            id: envText
            x: Style.space(8)
            y: Style.space(8)
            width: parent.width - Style.space(16)
            text: root.phrases ? root.phrases.t("svc.mailEnv") : ""
            wrapMode: Text.WordWrap
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
}
