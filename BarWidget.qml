import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "camitzryden.yard"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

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
  property var releaseLists: ({})
  property string jobOut: ""

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property var phrases: strings

  readonly property string busyLine: {
    if (!busy || busyName === "") return ""
    if (busyKind === "releases") return strings.t("card.fetching").arg(busyName)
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
      next.push({
        name: name,
        phpWants: cleanConstraint(item.phpWants),
        nvmrc: cleanVersion(item.nvmrc),
        tools: tools
      })
      if (name === selectedSite) stillThere = true
    }
    sites = next
    if (!stillThere) selectedSite = ""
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
    id: jobProc
    stdout: SplitParser { onRead: function(line) { root.jobOut += line } }
    onExited: root.finishJob(root.jobOut)
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    centerFigures: false
    text: "\u{F031F} " + root.barLabel
    tooltipText: strings.t("bar.tooltip")
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) {
        root.refresh()
        if (root.popupOpen) root.refreshSites()
      } else {
        root.popupOpen = !root.popupOpen
        if (root.popupOpen) root.refreshSites()
      }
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
