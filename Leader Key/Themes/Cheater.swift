import Foundation
import SwiftUI

enum Cheater {
  class Window: MainWindow {
    override var hasCheatsheet: Bool { return false }

    required init(controller: Controller) {
      super.init(controller: controller, contentRect: NSRect(x: 0, y: 0, width: 0, height: 0))
      let view = AnimationEnabledProvider(content: Cheatsheet.CheatsheetView())
        .environmentObject(self.controller.userState)
        .environmentObject(self.controller.userConfig)

      let hostingView = DropEnabledHostingView(rootView: view)

      // Set up drag state callback
      hostingView.onDragStateChange = { [weak self] isDragging in
        DispatchQueue.main.async {
          self?.controller.userState.isDraggingFile = isDragging
        }
      }

      // Set up drop callback
      hostingView.onFileDrop = { [weak self] urls in
        print("🎯 Cheater received \(urls.count) dropped file(s)")
        self?.handleFileDrop(urls: urls)
      }

      contentView = hostingView
    }

    override func show(on screen: NSScreen, after: (() -> Void)?) {
      // Window uses contentRect (0,0,0,0); SwiftUI layout is async. Show invisibly first
      // so layout runs, then position and fade in. Fixes wrong position on first show
      // after config reload (frame was 0x0 before layout completed).
      alphaValue = 0
      setFrameOrigin(NSPoint(x: 0, y: 0))
      makeKeyAndOrderFront(nil)

      DispatchQueue.main.async { [weak self] in
        guard let self = self else { return }
        let center = screen.center()
        let newOriginX = center.x - frame.width / 2
        let newOriginY = center.y - frame.height / 2 + frame.height / 8
        self.setFrameOrigin(NSPoint(x: newOriginX, y: newOriginY))

        fade(direction: .in, slide: .up(distance: 50), reduceMotion: AnimationGate.systemReduceMotion)
        {
          after?()
        }
      }
    }

    override func hide(after: (() -> Void)?) {
      fade(
        direction: .out, slide: .down(distance: 50), reduceMotion: AnimationGate.systemReduceMotion
      ) {
        self.close()
        after?()
      }
    }

    override func notFound() {
      shake(reduceMotion: AnimationGate.systemReduceMotion)
    }
  }
}
