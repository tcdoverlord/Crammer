import LocalizedClientLink from "@modules/common/components/localized-client-link"

const Hero = () => {
  return (
    <section className="relative isolate overflow-hidden bg-[#101c30] text-white border-b border-[#27476a]">
      <div aria-hidden="true" className="absolute inset-0 -z-10 bg-[radial-gradient(ellipse_at_top_right,_#225e96_0%,_transparent_65%)]" />
      <div className="content-container flex min-h-[480px] flex-col justify-center items-start py-20 gap-6 small:min-h-[580px]">
        <p className="text-xs font-semibold uppercase tracking-[0.24em] text-[#92d5ff]">Crammer / Commerce reimagined</p>
        <h1 className="max-w-3xl text-5xl small:text-7xl font-semibold leading-[1.06] tracking-tight">Discover your next favorite.</h1>
        <p className="max-w-xl text-base small:text-xl leading-relaxed text-[#cedeee]">A modern shopping experience, built on a flexible headless commerce foundation.</p>
        <LocalizedClientLink href="/store" className="inline-flex items-center rounded-md bg-[#8ed1ff] px-6 py-4 font-semibold text-[#10263d] hover:bg-white focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-white">Explore the store <span aria-hidden="true" className="ml-3">→</span></LocalizedClientLink>
        <p className="text-xs text-[#b6c8da]">Developed by Talented Creative Design · Powered by Medusa</p>
      </div>
    </section>
  )
}

export default Hero
