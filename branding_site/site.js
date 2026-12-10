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

const flavorList = document.querySelector("#flavor-list");
const flavorControls = document.querySelector("[data-flavor-controls]");
if (flavorList && flavorControls) {
  const previous = flavorControls.querySelector("[data-flavor-prev]");
  const next = flavorControls.querySelector("[data-flavor-next]");
  const reduceMotion = matchMedia("(prefers-reduced-motion: reduce)");

  function updateFlavorControls() {
    const max = flavorList.scrollWidth - flavorList.clientWidth;
    flavorControls.hidden = max <= 1;
    previous.disabled = flavorList.scrollLeft <= 1;
    next.disabled = flavorList.scrollLeft >= max - 1;
  }

  function scrollFlavors(direction) {
    flavorList.scrollBy({
      left: direction * flavorList.clientWidth * 0.85,
      behavior: reduceMotion.matches ? "instant" : "smooth",
    });
  }

  previous.addEventListener("click", () => scrollFlavors(-1));
  next.addEventListener("click", () => scrollFlavors(1));
  flavorList.addEventListener("scroll", updateFlavorControls, { passive: true });
  window.addEventListener("resize", updateFlavorControls);
  updateFlavorControls();
}
