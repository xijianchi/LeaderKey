import SwiftUI

enum Breadcrumbs {
  static let dimension = 36.0
  static let margin = 8.0
  static let padding = 13.0

  class Window: MainWindow {
    required init(controller: Controller) {
      super.init(
        controller: controller,
        contentRect: NSRect(x: 0, y: 0, width: 0, height: 0))

      let view = AnimationEnabledProvider(content: MainView())
        .environmentObject(self.controller.userState)
      let hostingView = DropEnabledHostingView(rootView: view)

      // Set up drag state callback
      hostingView.onDragStateChange = { [weak self] isDragging in
        DispatchQueue.main.async {
          self?.controller.userState.isDraggingFile = isDragging
        }
      }

      // Set up drop callback
      hostingView.onFileDrop = { [weak self] urls in
        self?.handleFileDrop(urls: urls)
      }

      contentView = hostingView
    }

    override func show(on screen: NSScreen, after: (() -> Void)? = nil) {
      // Window uses contentRect (0,0,0,0); SwiftUI layout is async. Show invisibly first
      // so layout runs, then position and fade in. Fixes wrong position on first show
      // after config reload.
      alphaValue = 0
      setFrameOrigin(NSPoint(x: 0, y: 0))
      makeKeyAndOrderFront(nil)

      DispatchQueue.main.async { [weak self] in
        guard let self = self else { return }
        if self.controller.userState.navigationPath.isEmpty == true {
          self.setFrame(
            CGRect(
              x: Breadcrumbs.margin,
              y: Breadcrumbs.margin,
              width: Breadcrumbs.dimension,
              height: Breadcrumbs.dimension),
            display: true)
        } else {
          let width = self.frame.width > 0 ? self.frame.width : 200
          self.setFrame(
            CGRect(
              x: Breadcrumbs.margin,
              y: Breadcrumbs.margin,
              width: width,
              height: Breadcrumbs.dimension),
            display: true)

          self.contentAspectRatio = NSSize(width: 0, height: Breadcrumbs.dimension)
          self.contentMinSize = NSSize(width: 80, height: Breadcrumbs.dimension)
          self.contentMaxSize = NSSize(
            width: screen.frame.width - (Breadcrumbs.margin * 2),
            height: Breadcrumbs.dimension
          )
        }
        let newOriginX = screen.visibleFrame.origin.x + Breadcrumbs.margin
        let newOriginY = screen.visibleFrame.origin.y + Breadcrumbs.margin
        self.setFrameOrigin(NSPoint(x: newOriginX, y: newOriginY))

        fade(direction: .in, reduceMotion: AnimationGate.systemReduceMotion) {
          after?()
        }
      }
    }

    override func hide(after: (() -> Void)? = nil) {
      fade(direction: .out, reduceMotion: AnimationGate.systemReduceMotion) {
        super.hide(after: after)
      }
    }

    override func notFound() {
      shake(reduceMotion: AnimationGate.systemReduceMotion)
    }

    override func cheatsheetOrigin(cheatsheetSize: NSSize, useFinalFrame: Bool = false) -> NSPoint {
      return NSPoint(
        x: frame.minX,
        y: frame.maxY + Breadcrumbs.margin)
    }
  }

  struct MainView: View {
    @EnvironmentObject var userState: UserState

    var breadcrumbPath: [String] {
      return userState.navigationPath.map(\.displayName)
    }

    var body: some View {
      HStack(spacing: 0) {
        if breadcrumbPath.isEmpty {
          let text = Text("●")
            .foregroundStyle(.secondary)
            .padding(.horizontal, Breadcrumbs.padding)

          if userState.isShowingRefreshState {
            text.pulsate()
          } else {
            text
          }
        } else {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
              ForEach(0..<breadcrumbPath.count, id: \.self) { index in
                if index > 0 {
                  Image(systemName: "chevron.right")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                }

                let text = Text(breadcrumbPath[index])
                  .lineLimit(1)
                  .truncationMode(.middle)

                if userState.isShowingRefreshState {
                  text.pulsate()
                } else {
                  text
                }
              }
            }
            .padding(.horizontal, Breadcrumbs.padding)
          }
        }
      }
      .frame(height: Breadcrumbs.dimension)
      .fixedSize(horizontal: true, vertical: true)
      .font(.system(size: 14, weight: .medium, design: .rounded))
      .background(
        VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
      )
    }
  }
}
