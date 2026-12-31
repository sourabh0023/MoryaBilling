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
      { src: "/morya-misal-icon-256.png", sizes: "128x128", type: "image/png", purpose: "any" },
      { src: "/morya-app-icon.svg", sizes: "any", type: "image/svg+xml", purpose: "any maskable" }
    ]
  };
}
