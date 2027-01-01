// Run the same suites again through the Function with both HTTP doubles.
await import('./server.test.mjs?hosted')
await import('../client.test.mjs?hosted')
