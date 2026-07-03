/** @type {import('tailwindcss').Config} */
export default {
  content: ['./src/**/*.{astro,html,js,jsx,md,mdx,svelte,ts,tsx,vue}'],
  theme: {
    extend: {
      colors: {
        brand: {
          blue: '#3a7bd5',
          purple: '#6b3fa0',
          dark: '#1a1a2e',
        },
      },
      fontFamily: {
        sans: [
          '-apple-system',
          'PingFang SC',
          'Helvetica Neue',
          'sans-serif',
        ],
      },
    },
  },
  plugins: [],
};
