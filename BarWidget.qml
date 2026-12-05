import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "camitzryden.yard"
  implicitWidth: cluster.implicitWidth
  implicitHeight: cluster.implicitHeight

  readonly property bool previewMode: moduleName === "preview"
  property string barLabel: "PHP"
  property bool popupOpen: false
  property bool statusReady: false
  property bool miseReady: false
  property bool busy: false
  property string busyName: ""
  property string busyVersion: ""
  property string busyKind: ""
  property string notice: ""
  property string trouble: ""
  property var languages: []
  property var sites: []
  property string selectedSite: ""
  property bool scopeChosen: false
  property string page: "apps"
  property string selectedService: "mailpit"
  property var services: []
  property bool servicesReady: false
  property var phpini: ({ memory: "", upload: "", post: "", ini: "" })
  property bool phpReady: false
  property var releaseLists: ({})
  property string jobOut: ""

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property var phrases: strings

  readonly property string busyLine: {
    if (!busy || busyName === "") return ""
    if (busyKind === "releases") return strings.t("card.fetching").arg(busyName)
    if (busyKind === "open") return strings.t("card.opening").arg(busyName)
    if (busyKind === "service") return strings.t("card.serviceBusy").arg(busyName)
    if (busyKind === "star") return ""
    return strings.t("card.working").arg(busyName).arg(busyVersion)
  }

  function close() { popupOpen = false }

  function yardProgram() {
    var path = Qt.resolvedUrl("bin/yard").toString()
    if (path.startsWith("file://")) path = decodeURIComponent(path.substring(7))
    return path
  }

  function cleanVersion(value) {
    var text = String(value || "")
    return /^(latest|lts|[0-9]+(\.[0-9]+){0,3})$/.test(text) ? text : ""
  }

  function cleanName(value) {
    var text = String(value || "")
    if (text.indexOf("..") >= 0) return ""
    return /^[A-Za-z0-9][A-Za-z0-9._-]{0,80}$/.test(text) ? text : ""
  }

  function cleanConstraint(value) {
    var text = String(value || "")
    return /^[0-9.^| >=<~*xX-]{1,40}$/.test(text) ? text : ""
  }

  function cleanId(value) {
    var text = String(value || "")
    return /^[a-z][a-z0-9]{0,15}$/.test(text) ? text : ""
  }

  function cleanLabel(value) {
    var text = String(value || "")
    return /^[A-Za-z0-9.+# -]{1,32}$/.test(text) ? text : ""
  }

  function plain(value) {
    return String(value || "").replace(/[<>&\u0000-\u001f]/g, "").slice(0, 240)
  }

  function languageName(tool) {
    var key = "lang." + tool
    var translated = strings.t(key)
    if (translated && translated !== key) return translated
    for (var i = 0; i < languages.length; i++) {
      if (languages[i].id === tool && languages[i].label) return languages[i].label
    }
    return tool
  }

  function serviceName(id) {
    var key = "svc.name." + id
    var translated = strings.t(key)
    if (translated && translated !== key) return translated
    return id
  }

  function refresh() {
    if (previewMode || statusProc.running) return
    statusProc.command = [yardProgram(), "status"]
    statusProc.running = true
  }

  function refreshSites() {
    if (previewMode || sitesProc.running) return
    sitesProc.command = [yardProgram(), "sites"]
    sitesProc.running = true
  }

  function refreshServices() {
    if (previewMode || servicesProc.running) return
    servicesProc.command = [yardProgram(), "services"]
    servicesProc.running = true
  }

  function refreshPhp() {
    if (previewMode || phpProc.running) return
    phpProc.command = [yardProgram(), "phpini"]
    phpProc.running = true
  }

  function applySites(raw) {
    var data
    try { data = JSON.parse(String(raw || "")) } catch (e) { return }
    if (!data || data.ok !== true || !Array.isArray(data.sites)) return
    var next = []
    var stillThere = selectedSite === ""
    for (var i = 0; i < data.sites.length && next.length < 40; i++) {
      var item = data.sites[i]
      var name = cleanName(item && item.name)
      if (name === "") continue
      var tools = []
      var list = item.tools || []
      for (var j = 0; j < list.length && tools.length < 8; j++) {
        var id = cleanId(list[j] && list[j].id)
        if (id === "") continue
        var from = list[j].from
        tools.push({
          id: id,
          version: cleanVersion(list[j].version),
          from: from === "project" || from === "global" || from === "system" ? from : "none"
        })
      }
      var park = String(item.park || "")
      if (!/^[A-Za-z0-9._-]{1,32}$/.test(park)) park = ""
      var port = Number(item.port)
      if (!(port >= 8100 && port <= 8199)) port = 0
      next.push({
        name: name,
        park: park,
        phpWants: cleanConstraint(item.phpWants),
        nvmrc: cleanVersion(item.nvmrc),
        tools: tools,
        favorite: item.favorite === true,
        hasArtisan: item.hasArtisan === true,
        port: port
      })
      if (name === selectedSite) stillThere = true
    }
    sites = next
    if (!stillThere) selectedSite = ""
    if (!scopeChosen && selectedSite === "" && next.length > 0) {
      var pick = next[0].name
      for (var k = 0; k < next.length; k++) {
        if (next[k].favorite === true) {
          pick = next[k].name
          break
        }
      }
      selectedSite = pick
    }
  }

  function patchSite(name, fields) {
    var next = []
    for (var i = 0; i < sites.length; i++) {
      if (sites[i].name !== name) {
        next.push(sites[i])
        continue
      }
      var copy = {
        name: sites[i].name,
        park: sites[i].park,
        phpWants: sites[i].phpWants,
        nvmrc: sites[i].nvmrc,
        tools: sites[i].tools,
        favorite: sites[i].favorite,
        hasArtisan: sites[i].hasArtisan,
        port: sites[i].port
      }
      if (fields.favorite === true || fields.favorite === false) copy.favorite = fields.favorite
      if (fields.port >= 8100 && fields.port <= 8199) copy.port = fields.port
      next.push(copy)
    }
    sites = next
  }

  function applyServices(raw) {
    var data
    try { data = JSON.parse(String(raw || "")) } catch (e) { return }
    if (!data || data.ok !== true || !Array.isArray(data.services)) return
    var groups = { mail: true, database: true, cache: true, search: true, broadcast: true }
    var next = []
    for (var i = 0; i < data.services.length && next.length < 16; i++) {
      var item = data.services[i]
      var id = cleanId(item && item.id)
      if (id === "" || !groups[item.group]) continue
      var port = Number(item.port)
      var extra = Number(item.extraPort)
      if (!(port >= 1 && port <= 65535) || item.running !== true) port = 0
      if (!(extra >= 1 && extra <= 65535) || item.running !== true) extra = 0
      next.push({
        id: id,
        group: item.group,
        version: cleanVersion(item.version),
        installed: item.installed === true,
        running: item.running === true,
        controllable: item.controllable === true,
        autostart: item.autostart === true,
        port: port,
        extraPort: extra
      })
    }
    services = next
    servicesReady = true
  }

  function applyPhp(raw) {
    var data
    try { data = JSON.parse(String(raw || "")) } catch (e) { return }
    if (!data || data.ok !== true) return
    var memory = String(data.memory || "")
    var upload = String(data.upload || "")
    var post = String(data.post || "")
    var ini = String(data.ini || "")
    if (!/^(-1|[0-9]+[KMG]?)$/.test(memory)) memory = ""
    if (!/^(-1|[0-9]+[KMG]?)$/.test(upload)) upload = ""
    if (!/^(-1|[0-9]+[KMG]?)$/.test(post)) post = ""
    if (!/^\/[A-Za-z0-9._+/-]+$/.test(ini) || ini.indexOf("..") >= 0) ini = ""
    phpini = { memory: memory, upload: upload, post: post, ini: ini }
    phpReady = true
  }

  function siteNamed(name) {
    for (var i = 0; i < sites.length; i++) {
      if (sites[i].name === name) return sites[i]
    }
    return null
  }

  function applyStatus(raw) {
    var data
    try { data = JSON.parse(String(raw || "")) } catch (e) { return }
    if (!data || data.ok !== true || !Array.isArray(data.languages)) return
    var next = []
    var php = ""
    for (var i = 0; i < data.languages.length && next.length < 12; i++) {
      var item = data.languages[i]
      var id = cleanId(item && item.id)
      if (id === "") continue
      var installed = []
      var list = item.installed || []
      for (var j = 0; j < list.length && installed.length < 24; j++) {
        var version = cleanVersion(list[j])
        if (version !== "") installed.push(version)
      }
      var active = cleanVersion(item.active)
      next.push({
        id: id,
        label: cleanLabel(item.label),
        role: cleanLabel(item.role),
        active: active,
        source: item.source === "mise" || item.source === "system" ? item.source : "none",
        system: cleanVersion(item.system),
        installed: installed
      })
      if (id === "php") php = active
    }
    languages = next
    miseReady = data.mise === true
    statusReady = true
    if (!previewMode) barLabel = php !== "" ? php : "PHP"
  }

  function beginJob(kind, label) {
    if (busy || previewMode) return false
    var clean = plain(label)
    if (clean === "") return false
    busy = true
    busyKind = kind
    busyName = clean
    busyVersion = ""
    trouble = ""
    notice = ""
    jobOut = ""
    return true
  }

  function startOpen(kind) {
    var site = cleanName(selectedSite)
    if (site === "" || (kind !== "browser" && kind !== "editor" && kind !== "terminal" && kind !== "folder")) return
    if (!beginJob("open", site)) return
    jobProc.command = [yardProgram(), "open", site, kind]
    jobProc.running = true
  }

  function startStar() {
    var site = cleanName(selectedSite)
    if (site === "" || !beginJob("star", site)) return
    jobProc.command = [yardProgram(), "star", site]
    jobProc.running = true
  }

  function startService(action, id) {
    var service = cleanId(id)
    if (service === "" || (action !== "start" && action !== "stop" && action !== "open")) return
    if (!beginJob("service", serviceName(service))) return
    jobProc.command = [yardProgram(), "service", action, service]
    jobProc.running = true
  }

  function begin(kind, tool, version) {
    if (busy || previewMode) return false
    var id = cleanId(tool)
    if (id === "") return false
    busy = true
    busyKind = kind
    busyName = languageName(id)
    busyVersion = cleanVersion(version)
    trouble = ""
    notice = ""
    jobOut = ""
    return true
  }

  function startUse(tool, version) {
    var clean = cleanVersion(version)
    var site = cleanName(selectedSite)
    if (clean === "" || !begin("use", tool, clean)) return
    if (site !== "") jobProc.command = [yardProgram(), "isolate", site, cleanId(tool), clean]
    else jobProc.command = [yardProgram(), "use", cleanId(tool), clean]
    jobProc.running = true
  }

  function startSystem(tool) {
    var site = cleanName(selectedSite)
    if (!begin("system", tool, "")) return
    if (site !== "") jobProc.command = [yardProgram(), "unisolate", site, cleanId(tool)]
    else jobProc.command = [yardProgram(), "unuse", cleanId(tool)]
    jobProc.running = true
  }

  function startReleases(tool) {
    if (!begin("releases", tool, "")) return
    jobProc.command = [yardProgram(), "releases", cleanId(tool)]
    jobProc.running = true
  }

  function finishJob(raw) {
    busy = false
    busyKind = ""
    var text = String(raw || "")
    var brace = text.indexOf("{")
    if (brace > 0) text = text.slice(brace)
    var data
    try { data = JSON.parse(text) } catch (e) {
      trouble = strings.t("card.unreadable")
      return
    }
    if (!data || data.ok !== true) {
      var reason = plain(data && data.error)
      trouble = reason !== "" ? reason : strings.t("card.failed")
      return
    }
    var id = cleanId(data.id)
    if (data.action === "releases") {
      var versions = []
      var list = data.versions || []
      for (var i = 0; i < list.length && versions.length < 8; i++) {
        var version = cleanVersion(list[i])
        if (version !== "") versions.push(version)
      }
      var lists = Object.assign({}, releaseLists)
      lists[id] = versions
      releaseLists = lists
      return
    }
    var name = languageName(id)
    var site = cleanName(data.site)
    if (data.action === "isolate") {
      if (data.version === "latest" || data.version === "lts") notice = strings.t("card.isolatedLoose").arg(name).arg(site)
      else notice = strings.t("card.isolated").arg(name).arg(site).arg(cleanVersion(data.version))
      refreshSites()
      return
    }
    if (data.action === "unisolate") {
      notice = strings.t("card.unisolated").arg(name).arg(site)
      refreshSites()
      return
    }
    if (data.action === "open") {
      var opened = cleanName(data.site)
      var target = data.target
      var openedPort = Number(data.port)
      if (target === "browser" && openedPort >= 8100 && openedPort <= 8199) {
        patchSite(opened, { port: openedPort })
        notice = strings.t("card.serving").arg(opened).arg(String(openedPort))
      } else if (opened !== "" && (target === "editor" || target === "terminal" || target === "folder")) {
        notice = strings.t("card.opened").arg(opened)
      }
      return
    }
    if (data.action === "star") {
      var starred = cleanName(data.site)
      patchSite(starred, { favorite: data.favorite === true })
      notice = data.favorite === true
        ? strings.t("card.starred").arg(starred)
        : strings.t("card.unstarred").arg(starred)
      return
    }
    if (data.action === "service") {
      var serviceId = cleanId(data.id)
      notice = data.running === true
        ? strings.t("card.started").arg(serviceName(serviceId))
        : strings.t("card.stopped").arg(serviceName(serviceId))
      refreshServices()
      return
    }
    if (data.action === "system") notice = strings.t("card.usingSystem").arg(name)
    else if (data.version === "latest" || data.version === "lts") notice = strings.t("card.switchedLoose").arg(name)
    else notice = strings.t("card.switched").arg(name).arg(cleanVersion(data.version))
    refresh()
  }

  Component.onCompleted: if (!previewMode) refresh()

  Process {
    id: statusProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyStatus(text)
    }
  }

  Process {
    id: sitesProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applySites(text)
    }
  }

  Process {
    id: servicesProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyServices(text)
    }
  }

  Process {
    id: phpProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.applyPhp(text)
    }
  }

  Process {
    id: jobProc
    stdout: SplitParser { onRead: function(line) { root.jobOut += line } }
    onExited: root.finishJob(root.jobOut)
  }

  Item {
    id: cluster
    anchors.verticalCenter: parent.verticalCenter
    implicitWidth: mark.width + Style.space(4) + button.implicitWidth
    implicitHeight: button.implicitHeight

    Image {
      id: mark
      anchors.verticalCenter: parent.verticalCenter
      width: Style.bar.iconCanvas
      height: Style.bar.iconCanvas
      source: Qt.resolvedUrl("assets/yard.svg")
      fillMode: Image.PreserveAspectFit
      sourceSize.width: 64
      sourceSize.height: 64
      asynchronous: false
      mipmap: true
    }

    WidgetButton {
      id: button
      anchors.left: mark.right
      anchors.leftMargin: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter
      bar: root.bar
      centerFigures: false
      text: root.barLabel
      tooltipText: strings.t("bar.tooltip")
      onPressed: function(mouseButton) {
        if (mouseButton === Qt.RightButton) {
          root.refresh()
          if (root.popupOpen) {
            root.refreshSites()
            root.refreshServices()
            root.refreshPhp()
          }
        } else {
          root.popupOpen = !root.popupOpen
          if (root.popupOpen) {
            root.refreshSites()
            root.refreshServices()
            root.refreshPhp()
          }
        }
      }
    }

    MouseArea {
      anchors.left: parent.left
      anchors.right: button.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (root.bar) root.bar.showTooltip(button, strings.t("bar.tooltip"))
      onExited: if (root.bar) root.bar.hideTooltip(button)
      onClicked: function(mouse) { button.triggerPress(mouse.button) }
    }
  }

  Loader {
    id: cardLoader
    active: root.popupOpen && root.bar !== null
    sourceComponent: YardPopup {
      anchorItem: root
      bar: root.bar
      owner: root
      open: true
    }
  }
}
