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
  const position = flavorControls.querySelector("[data-flavor-position]");
  const cards = [...flavorList.children];
  const total = cards.length;
  const requestedFlavor = new URLSearchParams(location.search).get("flavor");
  let current = Math.max(0, cards.findIndex((card) => card.dataset.flavor === requestedFlavor));
  let swipeStart;

  function renderStack() {
    const midpoint = Math.floor(total / 2);
    cards.forEach((card, index) => {
      const offset = (index - current + total + midpoint) % total - midpoint;
      if (Math.abs(offset) <= 2) {
        card.dataset.stackOffset = String(offset);
      } else {
        delete card.dataset.stackOffset;
      }
      if (offset === 0) card.removeAttribute("aria-hidden");
      else card.setAttribute("aria-hidden", "true");
    });
    const title = cards[current].querySelector("h3").textContent;
    position.textContent = `${current + 1} / ${total}`;
    position.setAttribute("aria-label", `${title}, flavor ${current + 1} of ${total}`);
  }

  function rotateFlavors(direction) {
    current = (current + direction + total) % total;
    renderStack();
  }

  if (total > 1) {
    renderStack();
    flavorList.classList.add("flavor-stack");
    flavorControls.hidden = false;
    previous.addEventListener("click", () => rotateFlavors(-1));
    next.addEventListener("click", () => rotateFlavors(1));
    flavorList.addEventListener("keydown", (event) => {
      if (event.key !== "ArrowLeft" && event.key !== "ArrowRight") return;
      event.preventDefault();
      rotateFlavors(event.key === "ArrowLeft" ? -1 : 1);
    });
    flavorList.addEventListener("pointerdown", (event) => {
      if (event.pointerType === "touch" && event.isPrimary) {
        swipeStart = { x: event.clientX, y: event.clientY };
      }
    });
    flavorList.addEventListener("pointerup", (event) => {
      if (!swipeStart || !event.isPrimary) return;
      const x = event.clientX - swipeStart.x;
      const y = event.clientY - swipeStart.y;
      swipeStart = undefined;
      if (Math.abs(x) >= 45 && Math.abs(x) > Math.abs(y)) {
        rotateFlavors(x < 0 ? 1 : -1);
      }
    });
    flavorList.addEventListener("pointercancel", () => {
      swipeStart = undefined;
    });
  }
}
