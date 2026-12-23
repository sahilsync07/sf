import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import path from "path";
import fs from "fs";

// Smart fallback plugin: if a file doesn't exist in sf-hub/src, it pulls from ../Frontend/src
const fallbackToFrontend = () => {
  return {
    name: 'fallback-to-frontend',
    enforce: 'pre',
    resolveId(source) {
      let resolvedPath = null;

      if (source.startsWith('@/')) {
        resolvedPath = path.resolve(__dirname, 'src', source.slice(2));
      } else if (source.startsWith(path.resolve(__dirname, 'src'))) {
        resolvedPath = source;
      }

      if (resolvedPath) {
        const extensions = ['', '.js', '.vue', '/index.js'];
        for (const ext of extensions) {
          if (fs.existsSync(resolvedPath + ext) && fs.statSync(resolvedPath + ext).isFile()) {
            return resolvedPath + ext;
          }
        }

        const relativeToSrc = path.relative(path.resolve(__dirname, 'src'), resolvedPath);
        const frontendPath = path.resolve(__dirname, '../Frontend/src', relativeToSrc);

        for (const ext of extensions) {
          if (fs.existsSync(frontendPath + ext) && fs.statSync(frontendPath + ext).isFile()) {
            return frontendPath + ext;
          }
        }
      }
      return null;
    }
  };
};

export default defineConfig({
  plugins: [
    vue(),
    fallbackToFrontend()
  ],
  resolve: {
    dedupe: ['vue', 'pinia', 'vue-router'],
    alias: {
      '@': path.resolve(__dirname, 'src'),
      'vue': path.resolve(__dirname, 'node_modules/vue'),
      'pinia': path.resolve(__dirname, 'node_modules/pinia'),
      'vue-router': path.resolve(__dirname, 'node_modules/vue-router'),
      'vue3-toastify/dist/index.css': path.resolve(__dirname, '../Frontend/src/composables/empty.css'),
      'vue3-toastify': path.resolve(__dirname, '../Frontend/src/composables/useToast.js')
    }
  },
  build: {
    minify: true,
    sourcemap: false
  },
  base: "./",
});
