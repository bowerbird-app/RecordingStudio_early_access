import { Controller } from "@hotwired/stimulus"

const NARROW_SCREEN = "(max-width: 767px)"

export default class extends Controller {
  static targets = ["desktop", "mobile", "stage"]

  mount() {
    const template = this.templateForScreen()
    if (!template || !this.hasStageTarget) return
    if (this.stageTarget.childElementCount > 0) return

    this.stageTarget.append(template.content.cloneNode(true))
  }

  templateForScreen() {
    const narrow = window.matchMedia(NARROW_SCREEN).matches
    if (narrow && this.hasMobileTarget) return this.mobileTarget
    if (!narrow && this.hasDesktopTarget) return this.desktopTarget
    if (this.hasDesktopTarget) return this.desktopTarget

    return this.hasMobileTarget ? this.mobileTarget : null
  }

  teardown() {
    if (!this.hasStageTarget) return

    this.stageTarget.querySelectorAll("video").forEach((video) => {
      video.pause()
      if (video.readyState > 0) video.currentTime = 0
      video.removeAttribute("src")
      video.load()
    })

    this.stageTarget.querySelectorAll("iframe").forEach((frame) => {
      frame.src = "about:blank"
    })

    this.stageTarget.replaceChildren()
  }
}
