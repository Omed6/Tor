const byId = (id) => document.getElementById(id);
const status = byId("status");

const getSettings = () => ({
  mode: byId("mode").value,
  selector: byId("selector").value.trim() || "button",
  x: Number(byId("x").value) || 0,
  y: Number(byId("y").value) || 0,
  interval: Math.max(250, Number(byId("interval").value) || 1000),
  maxClicks: Math.max(1, Math.min(1000, Number(byId("maxClicks").value) || 100))
});

async function send(type, settings) {
  const [tab] = await browser.tabs.query({ active: true, currentWindow: true });
  if (!tab || !tab.id) throw new Error("Open a webpage in Safari first.");
  const response = await browser.tabs.sendMessage(tab.id, { type, settings });
  return response;
}

byId("start").addEventListener("click", async () => {
  try {
    const result = await send("TOR_START", getSettings());
    status.textContent = result.running ? "Running. Press Stop to finish." : "Could not start on this page.";
  } catch (error) {
    status.textContent = error.message + " Check Safari website permission.";
  }
});

byId("stop").addEventListener("click", async () => {
  try {
    await send("TOR_STOP");
    status.textContent = "Stopped.";
  } catch (error) {
    status.textContent = error.message;
  }
});