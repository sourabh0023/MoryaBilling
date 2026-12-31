import type { MetadataRoute } from "next";

export default function manifest(): MetadataRoute.Manifest {
  return {
    id: "/",
    name: "Morya Misal Billing",
    short_name: "MoryaBilling",
    description: "Restaurant billing and POS for Morya Misal",
    start_url: "/",
    scope: "/",
    display: "standalone",
    display_override: ["standalone", "minimal-ui"],
    orientation: "any",
    background_color: "#111315",
    theme_color: "#111315",
    categories: ["business", "food"],
    prefer_related_applications: false,
    icons: [
      { src: "/morya-misal-icon-256.png", sizes: "256x256", type: "image/png", purpose: "any" },
      { src: "/morya-misal-icon-256.png", sizes: "256x256", type: "image/png", purpose: "maskable" }
    ]
  };
}
