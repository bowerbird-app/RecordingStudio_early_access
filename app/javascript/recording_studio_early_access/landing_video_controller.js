import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["template", "stage"]

  mount() {
    if (!this.hasTemplateTarget || !this.hasStageTarget) return
    if (this.stageTarget.childElementCount > 0) return

    this.stageTarget.append(this.templateTarget.content.cloneNode(true))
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
