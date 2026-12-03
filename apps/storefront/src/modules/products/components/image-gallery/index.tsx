"use client"
// FG_LIGHTBOX_V2
import { useRef, useState } from "react"
import { HttpTypes } from "@medusajs/types"
import { Container } from "@modules/common/components/ui"
import Image from "next/image"

type ImageGalleryProps = {
  images: HttpTypes.StoreProductImage[]
}

const ImageGallery = ({ images }: ImageGalleryProps) => {
  const viewer = useRef<HTMLDialogElement>(null)
  const [active, setActive] = useState(0)
  const [zoom, setZoom] = useState(false)
  const photos = images.filter(image => !!image.url)
  const current = photos[active] || photos[0]
  const open = (url: string) => {
    setActive(Math.max(0, photos.findIndex(photo => photo.url === url)))
    setZoom(false)
    viewer.current?.showModal()
  }
  const move = (delta: number) => {
    if (!photos.length) return
    setActive(i => (i + delta + photos.length) % photos.length)
    setZoom(false)
  }
  return (
    <div className="flex items-start relative">
      <div className="flex flex-col flex-1 small:mx-16 gap-y-4">
        {images.map((image, index) => {
          return (
            <Container
              key={image.id}
              className="relative aspect-[29/34] w-full overflow-hidden bg-ui-bg-subtle"
              id={image.id}
            >
              {!!image.url && (
                <Image
                  src={image.url}
                  priority={index <= 2 ? true : false}
                  className="absolute inset-0 rounded-rounded"
                  alt={`Product image ${index + 1}`}
                  fill
                  sizes="(max-width: 576px) 280px, (max-width: 768px) 360px, (max-width: 992px) 480px, 800px"
                  style={{
                    objectFit: "cover",
                  }}
                />
              )}
              {!!image.url && (
                <button type="button" aria-label={`Enlarge product image ${index + 1}`}
                  onClick={() => open(image.url)}
                  className="absolute inset-0 z-10 h-full w-full cursor-zoom-in focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-[-4px]">
                  <span className="absolute bottom-3 right-3 rounded-full bg-white/90 px-3 py-2 text-sm text-black shadow" aria-hidden="true">Enlarge +</span>
                </button>
              )}
            </Container>
          )
        })}
      </div>
      <dialog ref={viewer} aria-label="Product image viewer"
        onClick={e => { if (e.target === e.currentTarget) viewer.current?.close() }}
        onKeyDown={e => { if (e.key === "ArrowLeft") move(-1); if (e.key === "ArrowRight") move(1) }}
        className="fixed inset-0 m-auto h-[94dvh] max-h-[94dvh] w-[96vw] max-w-[96vw] rounded-lg bg-white p-3 text-black backdrop:bg-black/80">
        <div className="flex h-full min-h-0 flex-col gap-2">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <span>{photos.length ? active + 1 : 0} / {photos.length}</span>
            <button type="button" onClick={() => setZoom(z => !z)} className="rounded border px-3 py-2">{zoom ? "Fit image" : "Zoom in"}</button>
            <button type="button" autoFocus onClick={() => viewer.current?.close()} className="rounded border px-3 py-2">Close</button>
          </div>
          <div className="relative min-h-0 flex-1 overflow-auto bg-gray-50">
            {current && (zoom ? (
              <img src={current.url} alt="Zoomed product image" className="block h-auto max-w-none" style={{ width: "200%" }} />
            ) : (
              <img src={current.url} alt="Full product image" className="absolute inset-0 h-full w-full object-contain" />
            ))}
          </div>
          {photos.length > 1 && <div className="flex justify-between">
            <button type="button" onClick={() => move(-1)} className="rounded border px-4 py-2">Previous</button>
            <button type="button" onClick={() => move(1)} className="rounded border px-4 py-2">Next</button>
          </div>}
        </div>
      </dialog>
    </div>
  )
}

export default ImageGallery
