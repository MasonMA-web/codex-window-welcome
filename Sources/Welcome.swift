import AppKit
import AVFoundation

let targetID="com.openai.codex"
struct ColdStartGate {
 var pending:Set<pid_t>=[]
 mutating func launch(_ pid:pid_t) { pending.insert(pid) }
 mutating func consume(_ pid:pid_t)->Bool { pending.remove(pid) != nil }
 mutating func terminate(_ pid:pid_t) { pending.remove(pid) }
}
func selfTest() {
 var g=ColdStartGate(); assert(!g.consume(1));g.launch(2);assert(g.consume(2));assert(!g.consume(2));g.launch(3);g.terminate(3);assert(!g.consume(3));print("PASS: existing app ignored, cold launch consumed once, warm activation ignored, termination clears state")
}
func ease(_ x:Double)->Double {let v=max(0,min(1,x));return v*v*v*(v*(v*6-15)+10)}
final class RippleView:NSView {
 override var isFlipped:Bool {true}
 var time=8.15
 let radii:[Double]
 init(radii:[Double]) {self.radii=radii;super.init(frame:.zero)}
 required init?(coder:NSCoder){fatalError()}
 func path(_ radius:Double)->NSBezierPath {
  let p=NSBezierPath();let s=min(bounds.width/1280,bounds.height/720)
  for j in 0..<radii.count {
   let a=Double(j)/Double(radii.count-1)*Double.pi*2-Double.pi/2
   let pt=NSPoint(x:bounds.midX+radius*radii[j]*cos(a)*s,y:bounds.midY+radius*radii[j]*sin(a)*s)
   if j==0 {p.move(to:pt)} else {p.line(to:pt)}
  };p.close();return p
 }
 override func draw(_ dirtyRect:NSRect) {
  NSColor.clear.setFill();dirtyRect.fill(using:.copy)
  let travel=max(0,min(1,(time-8.15)/1.2));let zoom=pow(travel,2.2)
  let radius=114+1100*zoom
  let inner=radius*0.94*ease((time-8.15)/0.5)
  let cover=NSBezierPath(rect:bounds);cover.windingRule = .evenOdd
  if inner>0 {cover.append(path(inner))}
  NSColor(calibratedRed:5/255,green:8/255,blue:13/255,alpha:1).setFill();cover.fill()
  let s=min(bounds.width/1280,bounds.height/720)
  for k in stride(from:5,through:1,by:-1) {
   let wave=path(radius*(1+Double(k)*0.23)+Double(k)*22)
   wave.lineWidth=max(1,(1+zoom*3)*s)
   NSColor(calibratedRed:0.52,green:0.51,blue:0.87,alpha:(0.10+0.025*Double(5-k))*(1-0.25*travel)).setStroke();wave.stroke()
  }
  let p=path(radius);p.lineWidth=(5+zoom*14)*s
  // Clip a blue/lilac gradient to the stroked silhouette.
  if let ctx=NSGraphicsContext.current?.cgContext {
   ctx.saveGState();let cg=CGMutablePath()
   for j in 0..<radii.count {
    let a=Double(j)/Double(radii.count-1)*Double.pi*2-Double.pi/2
    let pt=CGPoint(x:bounds.midX+radius*radii[j]*cos(a)*s,y:bounds.midY+radius*radii[j]*sin(a)*s)
    if j==0 {cg.move(to:pt)}else{cg.addLine(to:pt)}
   };cg.closeSubpath();ctx.addPath(cg);ctx.setLineWidth(p.lineWidth);ctx.replacePathWithStrokedPath();ctx.clip()
   let colors=[NSColor(calibratedRed:0.47,green:0.65,blue:1,alpha:1).cgColor,NSColor(calibratedRed:0.76,green:0.57,blue:0.96,alpha:1).cgColor] as CFArray
   if let gradient=CGGradient(colorsSpace:CGColorSpaceCreateDeviceRGB(),colors:colors,locations:[0,1]) {ctx.drawLinearGradient(gradient,start:CGPoint(x:bounds.midX-radius*s,y:bounds.midY-radius*s),end:CGPoint(x:bounds.midX+radius*s,y:bounds.midY+radius*s),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])};ctx.restoreGState()
  }
 }
}
final class Welcome:NSObject,NSApplicationDelegate {
 var status:NSStatusItem!
 var soundMenu:NSMenuItem?
 var soundEnabled:Bool {UserDefaults.standard.bool(forKey:"soundEnabled")}
 var gate=ColdStartGate()
 var pendingTimers:[pid_t:Timer]=[:]
 var panel:NSPanel?
 var player:AVPlayer?
 var playerLayer:AVPlayerLayer?
 var ripple:RippleView?
 var frameTimer:Timer?
 var startedAt:Date?
 var activePID:pid_t?
 var observers:[NSObjectProtocol]=[]
 var radii:[Double]=[]
 func applicationDidFinishLaunching(_ n:Notification) {
  UserDefaults.standard.register(defaults:["soundEnabled":true])
  let args=CommandLine.arguments
  if args.contains("--preview") {DistributedNotificationCenter.default().postNotificationName(Notification.Name("local.mason.welcome.preview"),object:nil,userInfo:nil,deliverImmediately:true);NSApp.terminate(nil);return}
  if args.contains("--inspect") {
   let pids=Set(NSRunningApplication.runningApplications(withBundleIdentifier:"local.mason.welcome").map{Int($0.processIdentifier)})
   let windows=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] ?? []
   for w in windows where pids.contains(w[kCGWindowOwnerPID as String] as? Int ?? -1) {print("overlay layer: \(w[kCGWindowLayer as String] ?? 0), bounds: \(w[kCGWindowBounds as String] ?? [:])")}
   NSApp.terminate(nil);return
  }
  if args.contains("--probe") {
   for a in NSRunningApplication.runningApplications(withBundleIdentifier:targetID) {print("target PID: \(a.processIdentifier), window: \(String(describing: windowBounds(a.processIdentifier)))")}
   NSApp.terminate(nil);return
  }
  if args.contains("--self-test") {selfTest();NSApp.terminate(nil);return}
  guard let url=Bundle.main.url(forResource:"shape",withExtension:"json"),let data=try? Data(contentsOf:url),let r=try? JSONDecoder().decode([Double].self,from:data) else {NSApp.terminate(nil);return};radii=r
  status=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength);status.button?.title="M"
  let menu=NSMenu();menu.addItem(withTitle:"Mason 启动动画 · 运行中",action:nil,keyEquivalent:"")
  let preview=menu.addItem(withTitle:"在当前 Codex 窗口预览",action:#selector(preview),keyEquivalent:"");preview.target=self
  let soundItem=menu.addItem(withTitle:"音效（低音量）",action:#selector(toggleSound),keyEquivalent:"");soundItem.target=self;soundItem.state=soundEnabled ? .on : .off;soundMenu=soundItem
  let stop=menu.addItem(withTitle:"关闭当前动画",action:#selector(stopAnimation),keyEquivalent:"");stop.target=self
  menu.addItem(NSMenuItem.separator());let quit=menu.addItem(withTitle:"退出监听",action:#selector(quit),keyEquivalent:"q");quit.target=self;status.menu=menu
  observers.append(DistributedNotificationCenter.default().addObserver(forName:Notification.Name("local.mason.welcome.preview"),object:nil,queue:.main){[weak self] _ in self?.preview()})
  let nc=NSWorkspace.shared.notificationCenter
  observers.append(nc.addObserver(forName:NSWorkspace.didLaunchApplicationNotification,object:nil,queue:.main){[weak self] n in
   guard let app=n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, app.bundleIdentifier==targetID else{return};self?.watch(app.processIdentifier)
  })
  observers.append(nc.addObserver(forName:NSWorkspace.didTerminateApplicationNotification,object:nil,queue:.main){[weak self] n in
   guard let app=n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else{return};self?.gate.terminate(app.processIdentifier);self?.pendingTimers.removeValue(forKey:app.processIdentifier)?.invalidate();if self?.activePID==app.processIdentifier {self?.stopAnimation()}
  })
 }
 func windowBounds(_ pid:pid_t)->NSRect? {
  guard let list=CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],kCGNullWindowID) as? [[String:Any]] else{return nil}
  let candidates=list.filter {($0[kCGWindowOwnerPID as String] as? Int)==Int(pid) && ($0[kCGWindowLayer as String] as? Int)==0}
  for w in candidates {
   guard let b=w[kCGWindowBounds as String] as? [String:Any],let rect=CGRect(dictionaryRepresentation:b as CFDictionary),rect.width>400,rect.height>250 else{continue}
   let top=NSScreen.screens.first?.frame.maxY ?? 0
   return NSRect(x:rect.minX,y:top-rect.maxY,width:rect.width,height:rect.height)
  };return nil
 }
 func watch(_ pid:pid_t) {
  gate.launch(pid);let deadline=Date().addingTimeInterval(25)
  pendingTimers[pid]?.invalidate()
  pendingTimers[pid]=Timer.scheduledTimer(withTimeInterval:0.1,repeats:true){[weak self] timer in
   guard let self=self else{timer.invalidate();return}
   if Date()>deadline {timer.invalidate();self.pendingTimers.removeValue(forKey:pid);self.gate.terminate(pid);return}
   guard NSWorkspace.shared.frontmostApplication?.processIdentifier==pid,let rect=self.windowBounds(pid) else{return}
   timer.invalidate();self.pendingTimers.removeValue(forKey:pid)
   if self.gate.consume(pid) {self.play(pid,rect)}
  }
 }
 func play(_ pid:pid_t,_ rect:NSRect) {
  stopAnimation();guard let url=Bundle.main.url(forResource:"intro",withExtension:"mp4") else{return}
  activePID=pid
  let p=NSPanel(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
  p.isOpaque=false;p.backgroundColor = .clear;p.hasShadow=false;p.ignoresMouseEvents=true;p.hidesOnDeactivate=false;p.level = .floating;p.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary]
  let root=NSView(frame:NSRect(origin:.zero,size:rect.size));root.wantsLayer=true;root.layer?.backgroundColor=NSColor.clear.cgColor
  let av=AVPlayer(url:url);av.isMuted = !soundEnabled;av.volume=0.35;let video=AVPlayerLayer(player:av);video.videoGravity = .resizeAspect;video.backgroundColor=NSColor(calibratedRed:5/255,green:8/255,blue:13/255,alpha:1).cgColor;video.frame=root.bounds;root.layer?.addSublayer(video)
  let rv=RippleView(radii:radii);rv.frame=root.bounds;rv.autoresizingMask=[.width,.height];rv.isHidden=true;root.addSubview(rv)
  p.contentView=root;panel=p;player=av;playerLayer=video;ripple=rv;p.orderFrontRegardless();av.play();startedAt=Date()
  frameTimer=Timer.scheduledTimer(withTimeInterval:1/60,repeats:true){[weak self] _ in self?.tick()}
 }
 func tick() {
  guard let pid=activePID,let panel=panel,let av=player else{return}
  guard NSWorkspace.shared.frontmostApplication?.processIdentifier==pid,let rect=windowBounds(pid) else{stopAnimation();return}
  if panel.frame != rect {panel.setFrame(rect,display:true);playerLayer?.frame=panel.contentView?.bounds ?? .zero}
  let t=av.currentTime().seconds
  if t>=8.15 {playerLayer?.isHidden=true;ripple?.isHidden=false;ripple?.time=t;ripple?.needsDisplay=true}
  if t>=9.36 || (startedAt != nil && Date().timeIntervalSince(startedAt!)>16) {stopAnimation()}
 }
 @objc func toggleSound() {
  let enabled = !soundEnabled
  UserDefaults.standard.set(enabled,forKey:"soundEnabled")
  soundMenu?.state=enabled ? .on : .off
  player?.isMuted = !enabled
 }
 @objc func preview() {guard let app=NSRunningApplication.runningApplications(withBundleIdentifier:targetID).first,let rect=windowBounds(app.processIdentifier) else{return};app.activate(options:[]);play(app.processIdentifier,rect)}
 @objc func stopAnimation() {frameTimer?.invalidate();frameTimer=nil;player?.pause();panel?.orderOut(nil);panel=nil;player=nil;playerLayer=nil;ripple=nil;activePID=nil;startedAt=nil}
 @objc func quit(){stopAnimation();NSApp.terminate(nil)}
}
// Keep the state-machine test runnable without a graphical login session.
if CommandLine.arguments.contains("--self-test") {
 selfTest()
} else {
 let app=NSApplication.shared
 let delegate=Welcome()
 app.delegate=delegate
 app.setActivationPolicy(.accessory)
 app.run()
}
