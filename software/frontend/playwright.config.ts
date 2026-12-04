import { defineConfig } from '@playwright/test'
import { env } from 'node:process'

const baseURL = 'http://127.0.0.1:4180'

export default defineConfig({
  testDir: './tests',
  use: { baseURL, channel: env.PLAYWRIGHT_CHROMIUM_CHANNEL },
  webServer: {
    command: 'npm run dev -- --host 127.0.0.1 --port 4180 --strictPort',
    url: baseURL,
    reuseExistingServer: false,
  },
})
