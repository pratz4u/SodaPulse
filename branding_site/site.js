"use strict";

const pourPreview = document.querySelector("[data-pour-preview]");
if (pourPreview) {
  const modes = {
    sparkling: { name: "Sparkling", description: "Full fizz, served chilled." },
    light: { name: "Light Sparkling", description: "Gentler bubbles, served chilled." },
    cold: { name: "Cold", description: "Chilled still water." },
    hot: { name: "Hot", description: "Hot still water." },
  };
  const display = pourPreview.querySelector(".builder-display");
  const name = pourPreview.querySelector("[data-pour-name]");
  const description = pourPreview.querySelector("[data-pour-description]");

  function updatePour() {
    const modeKey = pourPreview.querySelector('[name="mode"]:checked').value;
    const volume = Number(pourPreview.querySelector('[name="volume"]:checked').value);
    const mode = modes[modeKey];
    display.dataset.mode = modeKey;
    display.style.setProperty("--fill", `${8 + (volume / 500) * 82}%`);
    name.textContent = `${mode.name} · ${volume} mL`;
    description.textContent = mode.description;
  }

  pourPreview.addEventListener("change", updatePour);
  updatePour();
}

const contactForm = document.querySelector("[data-contact-form]");
if (contactForm) {
  const action = contactForm.getAttribute("action");
  const recipient = action.slice("mailto:".length);
  const emailEnabled = recipient.includes("@") && !recipient.toLowerCase().endsWith(".example");
  const emailLink = document.querySelector("[data-contact-email]");
  emailLink.textContent = recipient;
  if (emailEnabled) {
    emailLink.href = action;
    contactForm.querySelector('button[type="submit"]').disabled = false;
    contactForm.querySelector("[data-contact-hint]").textContent =
      "Your email app opens a draft. Review and send it from there.";
  }

  const topic = contactForm.elements.namedItem("topic");
  const status = contactForm.querySelector("[data-form-status]");
  const topicFromLink = new URLSearchParams(location.search).get("topic");
  const validTopic = Array.from(topic.options).find(
    (option) => !option.disabled && option.value === topicFromLink
  );
  if (validTopic) topic.value = validTopic.value;

  contactForm.addEventListener("submit", (event) => {
    event.preventDefault();
    if (!emailEnabled) return;
    const fields = new FormData(contactForm);
    const topicLabel = topic.selectedOptions[0].textContent.trim();
    const subject = `SodaPulse · ${topicLabel}`;
    const body = [
      `Name: ${fields.get("name").trim()}`,
      `Reply email: ${fields.get("email").trim()}`,
      `Topic: ${topicLabel}`,
      "",
      fields.get("message").trim(),
    ].join("\r\n");

    status.textContent = "If a draft didn’t open, use the email address beside the form.";
    location.href = `${action}?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(body)}`;
  });
}

const homeNav = document.querySelector(".page-home .site-nav");
if (homeNav) {
  const links = Array.from(homeNav.querySelectorAll("a"));

  function updateCurrentLink() {
    const current = links.find((link) => link.hash && link.hash === location.hash);
    for (const link of links) link.removeAttribute("aria-current");
    (current || links[0]).setAttribute("aria-current", current ? "location" : "page");
  }

  window.addEventListener("hashchange", updateCurrentLink);
  updateCurrentLink();
}

const proximityMedia = matchMedia("(hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference)");
if (proximityMedia.matches) {
  const textElements = [...document.querySelectorAll(
    "h1, h2, h3, h4, p, a, strong, small, span, label, legend, button, li, dt, dd"
  )].filter((element) => [...element.childNodes].some(
    (node) => node.nodeType === Node.TEXT_NODE && node.textContent.trim()
  ));
  const textWeights = new Map(textElements.map(
    (element) => [element, Number(getComputedStyle(element).fontWeight)]
  ));
  const radius = 105;
  let point;
  let frame = 0;
  let active = new Set();

  function updateProximity() {
    frame = 0;
    const nearby = new Map();
    if (point) {
      for (const element of textElements) {
        const rect = element.getBoundingClientRect();
        if (!rect.width || !rect.height) continue;
        const x = Math.max(rect.left - point.x, point.x - rect.right, 0);
        const y = Math.max(rect.top - point.y, point.y - rect.bottom, 0);
        const distance = Math.hypot(x, y);
        if (distance < radius) {
          nearby.set(element, Math.min(900, textWeights.get(element) + 65 * (1 - distance / radius)));
        }
      }
    }
    for (const element of active) {
      if (nearby.has(element)) continue;
      element.classList.remove("proximity-text");
      element.style.removeProperty("--proximity-weight");
    }
    for (const [element, weight] of nearby) {
      element.style.setProperty("--proximity-weight", String(Math.round(weight)));
      element.classList.add("proximity-text");
    }
    active = new Set(nearby.keys());
  }

  function queueProximityUpdate() {
    if (!frame) frame = requestAnimationFrame(updateProximity);
  }

  window.addEventListener("pointermove", (event) => {
    if (!proximityMedia.matches || event.pointerType === "touch") return;
    point = { x: event.clientX, y: event.clientY };
    queueProximityUpdate();
  }, { passive: true });
  window.addEventListener("scroll", queueProximityUpdate, { passive: true });
  document.documentElement.addEventListener("pointerleave", () => {
    point = undefined;
    queueProximityUpdate();
  });
  proximityMedia.addEventListener("change", () => {
    point = undefined;
    queueProximityUpdate();
  });
}
