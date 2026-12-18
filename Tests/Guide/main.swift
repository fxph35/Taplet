import SwiftUI

let screens = [CGRect(x:0,y:32,width:1280,height:760), CGRect(x:-1440,y:-30,width:1440,height:900)]
for screen in screens {
    for pos in [screen.minX-80,screen.midX,screen.maxX-450] {
        let window = CGRect(x:pos,y:screen.minY,width:720,height:600)
        let rect = AccessGuide.frame(window:window,visible:screen)
        precondition(screen.contains(rect))
        precondition(rect.width > 300 && rect.minY >= screen.minY)
    }
}
print("PASS: guide placement on primary and left-hand displays")

let visible = CGRect(x:0,y:0,width:2560,height:1410)
let bounds = AccessGuide.appKitBounds(CGRect(x:1390,y:358,width:740,height:625),mainHeight:1440)
precondition(bounds.minY == 457)
let anchor = AccessGuide.frame(window:bounds,visible:visible)
precondition(anchor.maxY == bounds.minY + 44 && anchor.midX == bounds.midX + 116)
let moved = AccessGuide.frame(window:bounds.offsetBy(dx:-200,dy:80),visible:visible)
precondition(moved == anchor.offsetBy(dx:-200,dy:80))
let resized = AccessGuide.frame(window:bounds.insetBy(dx:0,dy:50),visible:visible)
precondition(resized.maxY == anchor.maxY + 50)
print("PASS: Settings coordinates, edge alignment, move and resize")
precondition(AccessGuide.isAuthPrompt("com.apple.SecurityAgent"))
precondition(AccessGuide.isAuthPrompt("com.apple.CoreServicesUIAgent"))
precondition(AccessGuide.isAuthPrompt("com.apple.LocalAuthentication.UIAgent"))
precondition(!AccessGuide.isAuthPrompt("com.apple.Safari"))
precondition(!AccessGuide.isAuthPrompt(nil))
print("PASS: auth prompt detection preserves guide during system authentication")
let dock = CGRect(x: 500, y: 600, width: 422, height: 172)
precondition(AccessGuide.isOccluded(dock, by: [CGRect(x: 600, y: 620, width: 300, height: 200)]))
precondition(!AccessGuide.isOccluded(dock, by: [CGRect(x: 0, y: 0, width: 400, height: 400)]))
print("PASS: dock occlusion detection works for overlapping and disjoint windows")
