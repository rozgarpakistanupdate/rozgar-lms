// Vercel serverless entry point — re-exports the Express app.
// Vercel maps this file to the /api/index function; vercel.json rewrites
// every /api/* request here, so the whole Express API runs as one
// serverless function (no card needed on the Vercel free Hobby plan).
module.exports = require("../server.js");
