import { Controller } from "@hotwired/stimulus"

const MAX_SIDE = 1800
const QUALITY = 0.85
const SHRINKABLE = ["image/jpeg", "image/png", "image/webp"]

export default class extends Controller {
  static targets = ["input", "preview", "chosen", "name", "fileIcon"]

  disconnect() {
    this.clearPreview()
  }

  async pick() {
    this.clearPreview()
    const file = this.inputTarget.files[0]
    if (!file) return
    this.originalName = file.name

    const smaller = await this.shrink(file)
    if (smaller !== file) {
      const transfer = new DataTransfer()
      transfer.items.add(smaller)
      this.inputTarget.files = transfer.files
    }
    this.showPreview(smaller)
  }

  async shrink(file) {
    if (!SHRINKABLE.includes(file.type)) return file
    try {
      const bitmap = await createImageBitmap(file)
      const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height))
      const canvas = document.createElement("canvas")
      canvas.width = Math.round(bitmap.width * scale)
      canvas.height = Math.round(bitmap.height * scale)
      canvas.getContext("2d").drawImage(bitmap, 0, 0, canvas.width, canvas.height)
      bitmap.close()

      const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/jpeg", QUALITY))
      if (!blob || blob.size >= file.size) return file
      return new File([blob], "scan.jpg", { type: "image/jpeg" })
    } catch {
      return file
    }
  }

  showPreview(file) {
    this.nameTarget.textContent = `${this.originalName} (${this.formatSize(file.size)})`
    this.fileIconTarget.hidden = false
    this.chosenTarget.hidden = false

    if (!file.type.startsWith("image/")) return
    this.previewUrl = URL.createObjectURL(file)
    this.previewTarget.onload = () => { this.fileIconTarget.hidden = true }
    this.previewTarget.onerror = () => { this.previewTarget.hidden = true }
    this.previewTarget.src = this.previewUrl
    this.previewTarget.hidden = false
  }

  clearPreview() {
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
    this.previewUrl = null
    if (this.hasPreviewTarget) this.previewTarget.hidden = true
    if (this.hasChosenTarget) this.chosenTarget.hidden = true
  }

  formatSize(bytes) {
    return bytes < 1024 * 1024 ? `${Math.max(1, Math.round(bytes / 1024))} KB` : `${(bytes / 1024 / 1024).toFixed(1)} MB`
  }
}
