import { fileURLToPath, URL } from 'node:url';
import { defineConfig } from 'vitest/config';
import vue from '@vitejs/plugin-vue';

export default defineConfig({
    resolve: {
        alias: {
            '@': fileURLToPath(new URL('./src', import.meta.url)),
            'vue3-toastify/dist/index.css': fileURLToPath(new URL('./src/composables/empty.css', import.meta.url)),
            'vue3-toastify': fileURLToPath(new URL('./src/composables/useToast.js', import.meta.url))
        }
    },
    plugins: [vue()],
    test: {
        globals: true,
        environment: 'jsdom',
        setupFiles: './tests/setup.js',
        coverage: {
            provider: 'v8',
            reporter: ['text', 'json', 'html'],
            exclude: [
                'node_modules/',
                'tests/',
                '*.config.js',
                'dist/'
            ]
        }
    },
});
