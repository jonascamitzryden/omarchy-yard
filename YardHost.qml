import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

// Shared Yard state for the bar card and the standalone window.
Item {
  id: root

  property bool previewMode: false
  property string phpLabel: "PHP"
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
  property var phpini: ({ memory: "", upload: "", post: "", ini: "", version: "" })
  property bool phpReady: false
  property bool phpRefreshPending: false
  property var releaseLists: ({})
  property string jobOut: ""

  signal dismissed()

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property var phrases: strings

  readonly property string busyLine: {
    if (!busy || busyName === "") return ""
    if (busyKind === "releases") return strings.t("card.fetching").arg(busyName)
    if (busyKind === "open") return strings.t("card.opening").arg(busyName)
    if (busyKind === "service") return strings.t("card.serviceBusy").arg(busyName)
    if (busyKind === "star") return ""
    if (busyKind === "install") return strings.t("card.installing").arg(busyName).arg(busyVersion)
    if (busyKind === "remove") return strings.t("card.removing").arg(busyName).arg(busyVersion)
    if (busyKind === "update") return strings.t("card.updating").arg(busyName).arg(busyVersion)
    if (busyKind === "phpini") return strings.t("card.phpSaving").arg(busyVersion)
    if (busyKind === "link") return strings.t("apps.adding").arg(busyName)
    if (busyKind === "hide") return strings.t("apps.hiding").arg(busyName)
    if (busyKind === "show") return strings.t("apps.showing").arg(busyName)
    if (busyKind === "unlink") return strings.t("apps.removing").arg(busyName)
    return strings.t("card.working").arg(busyName).arg(busyVersion)
  }

  function close() { dismissed() }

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

  function cleanPath(value) {
    var text = String(value || "")
    if (text.indexOf("..") >= 0) return ""
    return /^\/[A-Za-z0-9._+/-]+$/.test(text) ? text : ""
  }

  function scopedName() {
    var site = siteNamed(selectedSite)
    if (!site || site.hidden === true || site.missing === true) return ""
    return cleanName(selectedSite)
  }

  function cleanConstraint(value) {
    var text = String(value || "")
    return /^[0-9.^| >=<~*xX-]{1,40}$/.test(text) ? text : ""
  }

  function cleanCommand(value) {
    var text = String(value || "")
    if (text === "composer install" || text === "npm install" || text === "npm run build") return text
    return ""
  }

  function cleanPackage(value) {
    var text = String(value || "")
    if (text.indexOf("..") >= 0) return ""
    return /^[a-z0-9][a-z0-9._-]*\/[a-z0-9][a-z0-9._-]*$/.test(text) ? text : ""
  }

  function cleanCount(value) {
    var count = Number(value)
    if (count >= 1 && count <= 500 && Math.floor(count) === count) return count
    return 0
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

  function phpSettingsVersion() {
    var site = siteNamed(scopedName())
    if (site && site.tools) {
      for (var i = 0; i < site.tools.length; i++) {
        if (site.tools[i].id === "php" && site.tools[i].from === "project") {
          var pinned = cleanVersion(site.tools[i].version)
          if (pinned !== "") return pinned
        }
      }
    }
    for (var j = 0; j < languages.length; j++) {
      if (languages[j].id === "php") return cleanVersion(languages[j].active)
    }
    return ""
  }

  function refreshPhp() {
    if (previewMode) return
    if (phpProc.running) {
      phpRefreshPending = true
      return
    }
    phpRefreshPending = false
    var version = phpSettingsVersion()
    if (version !== "") phpProc.command = [yardProgram(), "phpini", version]
    else phpProc.command = [yardProgram(), "phpini"]
    phpProc.running = true
  }

  onSelectedSiteChanged: refreshPhp()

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
      var folder = String(item.folder || "")
      if (folder.indexOf("..") >= 0 || !/^[A-Za-z0-9._-]{1,80}$/.test(folder)) folder = ""
      var port = Number(item.port)
      if (!(port >= 8100 && port <= 8199)) port = 0
      next.push({
        name: name,
        park: park,
        phpWants: cleanConstraint(item.phpWants),
        nodeWants: cleanConstraint(item.nodeWants),
        phpServing: cleanVersion(item.phpServing),
        nvmrc: cleanVersion(item.nvmrc),
        setupComposer: cleanCommand(item.setupComposer),
        setupPackage: cleanPackage(item.setupPackage),
        setupMissing: cleanCount(item.setupMissing),
        setupNpm: cleanCommand(item.setupNpm),
        setupBuild: cleanCommand(item.setupBuild),
        tools: tools,
        favorite: item.favorite === true,
        hasArtisan: item.hasArtisan === true,
        hasFront: item.hasFront === true,
        port: port,
        path: cleanPath(item.path),
        folder: folder,
        linked: item.linked === true,
        hidden: item.hidden === true,
        missing: item.missing === true
      })
      if (name === selectedSite) stillThere = true
    }
    sites = next
    if (!stillThere) selectedSite = ""
    if (!scopeChosen && selectedSite === "" && next.length > 0) {
      var pick = ""
      for (var k = 0; k < next.length; k++) {
        if (next[k].hidden === true || next[k].missing === true) continue
        if (pick === "") pick = next[k].name
        if (next[k].favorite === true) {
          pick = next[k].name
          break
        }
      }
      if (pick !== "") selectedSite = pick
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
        nodeWants: sites[i].nodeWants || "",
        phpServing: cleanVersion(sites[i].phpServing),
        nvmrc: sites[i].nvmrc,
        setupComposer: cleanCommand(sites[i].setupComposer),
        setupPackage: cleanPackage(sites[i].setupPackage),
        setupMissing: cleanCount(sites[i].setupMissing),
        setupNpm: cleanCommand(sites[i].setupNpm),
        setupBuild: cleanCommand(sites[i].setupBuild),
        tools: sites[i].tools,
        favorite: sites[i].favorite,
        hasArtisan: sites[i].hasArtisan,
        hasFront: sites[i].hasFront === true,
        port: sites[i].port,
        path: sites[i].path || "",
        folder: sites[i].folder || "",
        linked: sites[i].linked === true,
        hidden: sites[i].hidden === true,
        missing: sites[i].missing === true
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
    var version = cleanVersion(data.version)
    phpini = { memory: memory, upload: upload, post: post, ini: ini, version: version }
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
    phpLabel = php !== "" ? php : "PHP"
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
    var site = scopedName()
    if (site === "" || (kind !== "browser" && kind !== "editor" && kind !== "terminal" && kind !== "folder")) return
    if (!beginJob("open", site)) return
    jobProc.command = [yardProgram(), "open", site, kind]
    jobProc.running = true
  }

  function startLink(name, path) {
    var site = cleanName(name)
    var folder = cleanPath(path)
    if (site === "") {
      trouble = strings.t("apps.badName")
      notice = ""
      return
    }
    if (folder === "") {
      trouble = strings.t("apps.badPath")
      notice = ""
      return
    }
    if (!beginJob("link", site)) return
    jobProc.command = [yardProgram(), "link", site, folder]
    jobProc.running = true
  }

  function startHide() {
    var site = cleanName(selectedSite)
    if (site === "" || !beginJob("hide", site)) return
    jobProc.command = [yardProgram(), "hide", site]
    jobProc.running = true
  }

  function startShow() {
    var site = cleanName(selectedSite)
    if (site === "" || !beginJob("show", site)) return
    jobProc.command = [yardProgram(), "show", site]
    jobProc.running = true
  }

  function startUnlink() {
    var site = cleanName(selectedSite)
    if (site === "" || !beginJob("unlink", site)) return
    jobProc.command = [yardProgram(), "unlink", site]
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
    var site = scopedName()
    if (clean === "" || !begin("use", tool, clean)) return
    if (site !== "") jobProc.command = [yardProgram(), "isolate", site, cleanId(tool), clean]
    else jobProc.command = [yardProgram(), "use", cleanId(tool), clean]
    jobProc.running = true
  }

  function startInstall(tool, version) {
    var clean = cleanVersion(version)
    if (clean === "" || !begin("install", tool, clean)) return
    jobProc.command = [yardProgram(), "install", cleanId(tool), clean]
    jobProc.running = true
  }

  function startRemove(tool, version) {
    var clean = cleanVersion(version)
    if (clean === "" || !begin("remove", tool, clean)) return
    jobProc.command = [yardProgram(), "remove", cleanId(tool), clean]
    jobProc.running = true
  }

  function startUpdate(tool, version) {
    var clean = cleanVersion(version)
    if (clean === "" || !begin("update", tool, clean)) return
    jobProc.command = [yardProgram(), "update", cleanId(tool), clean]
    jobProc.running = true
  }

  function savePhp(memory, upload) {
    var version = phpSettingsVersion()
    var mem = String(memory || "")
    var up = String(upload || "")
    if (!/^(-1|[0-9]+[KMG]?)$/.test(mem) || !/^(-1|[0-9]+[KMG]?)$/.test(up)) {
      trouble = strings.t("php.invalid")
      notice = ""
      return
    }
    if (version === "" || !begin("phpini", "php", version)) return
    jobProc.command = [yardProgram(), "phpini", "save", version, mem, up]
    jobProc.running = true
  }

  function openPhpIni() {
    var version = phpSettingsVersion()
    if (version === "" || !beginJob("open", version)) return
    jobProc.command = [yardProgram(), "phpini", "open", version]
    jobProc.running = true
  }

  function startSystem(tool) {
    var site = scopedName()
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
    if (data.action === "link" || data.action === "hide" || data.action === "show" || data.action === "unlink") {
      if (data.action === "link") {
        notice = strings.t("apps.linked").arg(site)
        if (site !== "") {
          scopeChosen = true
          selectedSite = site
        }
      } else if (data.action === "hide") {
        notice = strings.t("apps.hiddenNotice").arg(site)
      } else if (data.action === "show") {
        notice = strings.t("apps.shownNotice").arg(site)
      } else {
        notice = strings.t("apps.unlinkedNotice").arg(site)
      }
      refreshSites()
      return
    }
    if (data.action === "isolate") {
      if (id === "php") notice = strings.t("card.isolatedPhp").arg(site).arg(cleanVersion(data.version))
      else if (data.version === "latest" || data.version === "lts") notice = strings.t("card.isolatedLoose").arg(name).arg(site)
      else notice = strings.t("card.isolated").arg(name).arg(site).arg(cleanVersion(data.version))
      refreshSites()
      if (id === "php") refreshPhp()
      return
    }
    if (data.action === "unisolate") {
      if (id === "php") notice = strings.t("card.unisolatedPhp").arg(site)
      else notice = strings.t("card.unisolated").arg(name).arg(site)
      refreshSites()
      if (id === "php") refreshPhp()
      return
    }
    if (data.action === "install" || data.action === "remove" || data.action === "update") {
      var installedVersion = cleanVersion(data.version)
      if (data.action === "install") notice = strings.t("card.installed").arg(name).arg(installedVersion)
      else if (data.action === "remove") notice = strings.t("card.removed").arg(name).arg(installedVersion)
      else notice = strings.t("card.updated").arg(name).arg(installedVersion)
      refresh()
      if (id === "php") {
        refreshSites()
        refreshPhp()
      }
      return
    }
    if (data.action === "phpini") {
      if (data.step === "save") {
        notice = strings.t("card.phpSaved").arg(cleanVersion(data.version))
        refreshSites()
        refreshPhp()
      }
      return
    }
    if (data.action === "open") {
      var opened = cleanName(data.site)
      var target = data.target
      var openedPort = Number(data.port)
      if (target === "browser" && openedPort >= 8100 && openedPort <= 8199) {
        patchSite(opened, { port: openedPort })
        notice = strings.t("card.serving").arg(opened)
        refreshSites()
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
    if (id === "php") {
      refreshSites()
      refreshPhp()
    }
  }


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
    onExited: {
      if (root.phpRefreshPending) root.refreshPhp()
    }
  }

  Process {
    id: jobProc
    stdout: SplitParser { onRead: function(line) { root.jobOut += line } }
    onExited: root.finishJob(root.jobOut)
  }
}
