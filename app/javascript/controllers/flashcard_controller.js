import { Controller } from "@hotwired/stimulus"

const SWIPE_DISTANCE = 100
const TAP_DISTANCE = 10
const GRADE_KEYS = { 1: "again", 2: "hard", 3: "good", 4: "easy" }

export default class extends Controller {
  static targets = ["scene", "flip", "grades", "form", "grade"]
  static values = { flipped: Boolean }

  connect() {
    this.dragging = false
    this.dragX = 0
    this.startX = 0
  }

  flippedValueChanged() {
    this.flipTarget.classList.toggle("flipped", this.flippedValue)
    this.gradesTarget.hidden = !this.flippedValue
  }

  toggle() {
    this.flippedValue = !this.flippedValue
  }

  pointerDown(event) {
    this.sceneTarget.setPointerCapture(event.pointerId)
    this.dragging = true
    this.startX = event.clientX
    this.sceneTarget.classList.add("dragging")
  }

  pointerMove(event) {
    if (!this.dragging) return
    this.dragX = event.clientX - this.startX
    this.renderDrag()
  }

  pointerUp() {
    if (!this.dragging) return
    const distance = this.dragX
    this.resetDrag()

    if (Math.abs(distance) < TAP_DISTANCE) return this.toggle()
    if (!this.flippedValue) return
    if (distance > SWIPE_DISTANCE) this.submitGrade("good")
    else if (distance < -SWIPE_DISTANCE) this.submitGrade("again")
  }

  pointerCancel() {
    this.resetDrag()
  }

  key(event) {
    if (event.target.closest("button, a, input, textarea, select")) return

    if (event.key === " " || event.key === "Enter") {
      event.preventDefault()
      this.toggle()
    } else if (this.flippedValue && GRADE_KEYS[event.key]) {
      this.submitGrade(GRADE_KEYS[event.key])
    }
  }

  submitGrade(grade) {
    const button = this.gradeTargets.find((target) => target.value === grade)
    this.formTarget.requestSubmit(button)
  }

  renderDrag() {
    const scene = this.sceneTarget
    scene.style.transform = `translateX(${this.dragX}px) rotate(${this.dragX / 25}deg)`
    scene.classList.toggle("glow-good", this.flippedValue && this.dragX > 40)
    scene.classList.toggle("glow-bad", this.flippedValue && this.dragX < -40)
  }

  resetDrag() {
    this.dragging = false
    this.dragX = 0
    const scene = this.sceneTarget
    scene.style.transform = ""
    scene.classList.remove("dragging", "glow-good", "glow-bad")
  }
}
