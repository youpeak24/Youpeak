import React from "react";
import { SOCIAL_LINKS } from "../config/site";
import { SocialIcon } from "./SocialIcons";

const CHANNEL_CONFIG = {
  Instagram: {
    bgClass: "bg-gradient-to-tr from-[#f58529] via-[#dd2a7b] to-[#8134af]",
    shadowClass:
      "shadow-[0_8px_20px_-4px_rgba(221,42,123,0.48)] hover:shadow-[0_12px_28px_-2px_rgba(221,42,123,0.72)]",
    ringClass: "focus-visible:ring-pink-300",
  },
  YouTube: {
    bgClass: "bg-gradient-to-tr from-[#cc0000] via-[#e60000] to-[#ff1a1a]",
    shadowClass:
      "shadow-[0_8px_20px_-4px_rgba(230,0,0,0.48)] hover:shadow-[0_12px_28px_-2px_rgba(230,0,0,0.72)]",
    ringClass: "focus-visible:ring-red-300",
  },
  Facebook: {
    bgClass: "bg-gradient-to-tr from-[#0866FF] to-[#1877F2]",
    shadowClass:
      "shadow-[0_8px_20px_-4px_rgba(24,119,242,0.48)] hover:shadow-[0_12px_28px_-2px_rgba(24,119,242,0.72)]",
    ringClass: "focus-visible:ring-blue-300",
  },
};

export default function FloatingSocialButtons() {
  return (
    <aside
      aria-label="Social media quick links"
      className="fixed bottom-[84px] sm:bottom-[96px] right-5 z-40 flex flex-col items-center w-14 sm:w-16 gap-2.5 sm:gap-3 print:hidden"
    >
      {SOCIAL_LINKS.map((item) => {
        const config = CHANNEL_CONFIG[item.name] || {};
        return (
          <a
            key={item.name}
            href={item.url}
            target="_blank"
            rel="noopener noreferrer"
            aria-label={item.label}
            title={item.label}
            className={`group relative flex h-11 w-11 sm:h-12 sm:w-12 items-center justify-center rounded-full text-white border border-white/30 ring-1 ring-black/5 backdrop-blur-sm transition-all duration-300 ease-out hover:scale-110 active:scale-95 focus-visible:outline-none focus-visible:ring-4 ${config.ringClass || "focus-visible:ring-white/80"} ${config.bgClass || ""} ${config.shadowClass || ""}`}
          >
            {/* Desktop Tooltip */}
            <span className="pointer-events-none absolute right-full mr-3 hidden items-center whitespace-nowrap rounded-xl border border-slate-700/60 bg-slate-900/95 px-3 py-1.5 text-xs font-semibold text-white shadow-xl backdrop-blur-md transition-all duration-200 opacity-0 group-hover:opacity-100 group-hover:-translate-x-1 sm:inline-flex">
              {item.label}
              <span
                className="absolute left-full top-1/2 -ml-1 -translate-y-1/2 border-4 border-transparent border-l-slate-900/95"
                aria-hidden="true"
              />
            </span>

            {/* Icon with playful hover rotation */}
            <span className="grid place-items-center transition-transform duration-300 group-hover:rotate-6 group-hover:scale-105">
              <SocialIcon name={item.name} className="h-5 w-5" />
            </span>
          </a>
        );
      })}
    </aside>
  );
}
