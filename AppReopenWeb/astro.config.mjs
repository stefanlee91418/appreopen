import { defineConfig } from 'astro/config';
import tailwind from '@astrojs/tailwind';

export default defineConfig({
  site: 'https://appreopen.bitack.cn',
  integrations: [tailwind()],
});
