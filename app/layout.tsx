import type { Metadata, Viewport } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "MoryaBilling | Restaurant POS",
  description: "Professional billing, bill history and sales reports for Morya Misal.",
  applicationName: "MoryaBilling",
  manifest: "/manifest.webmanifest",
  icons: {
    icon: [{ url: "/morya-app-icon.svg", type: "image/svg+xml", sizes: "any" }],
    shortcut: ["/morya-app-icon.svg"],
    apple: [{ url: "/morya-app-icon.svg", type: "image/svg+xml" }]
  },
  appleWebApp: {
    capable: true,
    title: "MoryaBilling",
    statusBarStyle: "black-translucent"
  }
};

export const viewport: Viewport = {
  themeColor: "#111315",
  width: "device-width",
  initialScale: 1
};

export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) {
  return <html lang="en"><body>{children}</body></html>;
}
