"use strict";

const menuToggle = document.querySelector(".nav-toggle");
if (menuToggle) {
  const header = menuToggle.closest(".site-header");
  const nav = document.getElementById(menuToggle.getAttribute("aria-controls"));
  const compactMenu = window.matchMedia("(max-width: 42rem), (max-width: 60rem) and (max-height: 32rem)");

  function closeMenu(restoreFocus = false) {
    if (menuToggle.getAttribute("aria-expanded") !== "true") return;
    menuToggle.setAttribute("aria-expanded", "false");
    if (restoreFocus) menuToggle.focus({ preventScroll: true });
  }

  menuToggle.parentElement.classList.add("has-compact-menu");
  menuToggle.hidden = false;
  menuToggle.addEventListener("click", () => {
    if (menuToggle.getAttribute("aria-expanded") === "true") closeMenu();
    else menuToggle.setAttribute("aria-expanded", "true");
  });
  nav.addEventListener("click", (event) => {
    if (event.target.closest("a")) closeMenu(event.detail === 0);
  });
  document.addEventListener("click", (event) => {
    if (!header.contains(event.target)) closeMenu();
  });
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") closeMenu(true);
  });
  compactMenu.addEventListener("change", () => closeMenu());
  window.addEventListener("pageshow", (event) => {
    if (event.persisted) closeMenu();
  });
}

const compactEffects = window.matchMedia("(max-width: 42rem), (pointer: coarse)");
const ambientMotion = window.matchMedia("(prefers-reduced-motion: no-preference)");

function addAmbientBubbles() {
  if (!ambientMotion.matches || document.querySelector(".ambient-bubbles")) return;

  const palette = ["#60f3ff", "#b49aff", "#ff69bd", "#7cf5bd", "#ffc586", "#76aaff", "#ff9fb0", "#b7f578"];
  const bubbleCount = 200;
  const layerCount = compactEffects.matches ? 2 : 5;
  const bubblesPerLayer = bubbleCount / layerCount;
  const field = document.createElement("div");
  field.className = "ambient-bubbles";
  field.setAttribute("aria-hidden", "true");

  const tile = document.createElement("canvas");
  const scale = Math.min(1, 960 / Math.max(window.innerWidth, window.innerHeight));
  tile.width = Math.ceil(window.innerWidth * scale);
  tile.height = Math.ceil(window.innerHeight * scale);
  const context = tile.getContext("2d");
  if (!context) return;

  // Paint each tile once, then let CSS move the tiles together.
  for (let layerIndex = 0; layerIndex < layerCount; layerIndex += 1) {
    context.clearRect(0, 0, tile.width, tile.height);
    for (let index = 0; index < bubblesPerLayer; index += 1) {
      const color = palette[(index + layerIndex) % palette.length];
      const x = (index + Math.random()) * tile.width / bubblesPerLayer;
      const radius = (2 + Math.random() ** 2 * 13) * scale;
      const y = radius + Math.random() * (tile.height - 2 * radius);
      context.beginPath();
      context.arc(x, y, radius, 0, Math.PI * 2);
      if (radius < 5 * scale) {
        context.fillStyle = `${color}28`;
        context.fill();
      } else {
        context.strokeStyle = `${color}30`;
        context.lineWidth = Math.max(1, scale);
        context.stroke();
      }
    }

    const layer = document.createElement("div");
    layer.className = "ambient-bubble-layer";
    layer.style.backgroundImage = `url("${tile.toDataURL()}")`;
    layer.style.setProperty("--bubble-cycle", `${19 + layerIndex * 4}s`);
    layer.style.setProperty("--bubble-phase", `-${layerIndex * 5}s`);
    field.append(layer);
  }
  document.body.prepend(field);
}

addAmbientBubbles();
ambientMotion.addEventListener("change", addAmbientBubbles);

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

const logoOverlay = document.querySelector("[data-logo-overlay]");
if (logoOverlay) {
  const bubbleField = logoOverlay.querySelector("[data-logo-bubbles]");
  const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  let hideLogoTimer;

  function startBubbles() {
    const bubbles = document.createDocumentFragment();
    const bubbleCount = 18;
    for (let index = 0; index < bubbleCount; index += 1) {
      const bubble = document.createElement("span");
      bubble.className = "logo-bubble";
      bubble.style.setProperty("--bubble-x", `${(index + Math.random()) * 100 / bubbleCount}%`);
      bubble.style.setProperty("--bubble-size", `${9 + 2 * ((index * 7) % bubbleCount)}px`);
      bubble.style.setProperty("--bubble-delay", `${Math.random() * .45}s`);
      bubble.style.setProperty("--bubble-duration", `${1.75 + Math.random() * .75}s`);
      bubbles.append(bubble);
    }
    bubbleField.replaceChildren(bubbles);
  }
  for (const button of document.querySelectorAll("[data-logo-trigger]")) {
    button.addEventListener("click", () => {
      logoOverlay.hidden = false;
      if (!reducedMotion.matches) startBubbles();
      window.clearTimeout(hideLogoTimer);
      hideLogoTimer = window.setTimeout(() => {
        logoOverlay.hidden = true;
        bubbleField.replaceChildren();
      }, 3000);
    });
  }
}

const homeNav = document.querySelector(".page-home .site-nav");
if (homeNav) {
  const [homeLink, ...links] = homeNav.querySelectorAll('a[href^="#"]');
  const header = homeNav.closest(".site-header");
  const sections = links.map((link) => ({
    link,
    target: document.querySelector(link.hash === "#explore-flavors" ? "#flavors-and-boosts" : link.hash),
  }));
  let currentLink = homeLink;
  let navigationFrame = 0;

  function updateCurrentLink() {
    navigationFrame = 0;
    const readingLine = header.getBoundingClientRect().bottom + 40;
    let visibleLink = homeLink;
    for (const { link, target } of sections) {
      if (target.getBoundingClientRect().top <= readingLine) visibleLink = link;
    }
    if (visibleLink === currentLink) return;
    currentLink.removeAttribute("aria-current");
    visibleLink.setAttribute("aria-current", visibleLink === homeLink ? "page" : "location");
    currentLink = visibleLink;
  }

  function scheduleNavigationUpdate() {
    if (!navigationFrame) navigationFrame = window.requestAnimationFrame(updateCurrentLink);
  }

  function updateAnchorOffset() {
    const offset = Math.ceil(header.getBoundingClientRect().height) + 12;
    document.body.style.setProperty("--anchor-offset", `${offset}px`);
    scheduleNavigationUpdate();
  }

  updateAnchorOffset();
  new ResizeObserver(updateAnchorOffset).observe(header);
  new ResizeObserver(scheduleNavigationUpdate).observe(document.querySelector("main"));
  window.addEventListener("scroll", scheduleNavigationUpdate, { passive: true });
  window.addEventListener("resize", scheduleNavigationUpdate);
  window.addEventListener("pageshow", scheduleNavigationUpdate);
}

const flavorList = document.querySelector("#flavor-list");
const flavorControls = document.querySelector("[data-flavor-controls]");
const flavorFilters = document.querySelector("[data-flavor-filters]");
if (flavorList && flavorControls && flavorFilters) {
  const previous = flavorControls.querySelector("[data-flavor-prev]");
  const next = flavorControls.querySelector("[data-flavor-next]");
  const position = flavorControls.querySelector("[data-flavor-position]");
  const details = flavorControls.querySelector("[data-flavor-details]");
  const emptyState = document.querySelector("[data-flavor-empty]");
  const filterButtons = [...flavorFilters.querySelectorAll("[data-filter]")];
  const cards = [...flavorList.children];
  for (let index = cards.length - 1; index > 0; index -= 1) {
    const swapIndex = Math.floor(Math.random() * (index + 1));
    [cards[index], cards[swapIndex]] = [cards[swapIndex], cards[index]];
  }
  let visibleCards;
  let current;
  let detailsPinned = false;
  let hoveredCard;
  let swipeStart;
  let swiped = false;

  function updateDetails() {
    const card = visibleCards[current];
    const flipped = detailsPinned || hoveredCard === card;
    card.toggleAttribute("data-flipped", flipped);
    card.querySelector(".flavor-front").setAttribute("aria-hidden", String(flipped));
    card.querySelector(".flavor-back").setAttribute("aria-hidden", String(!flipped));
    details.setAttribute("aria-expanded", String(flipped));
    details.textContent = flipped ? "Hide details" : "Show details";
  }

  function renderStack() {
    const total = visibleCards.length;
    const midpoint = Math.floor(total / 2);
    flavorList.hidden = total === 0;
    flavorControls.hidden = total === 0;
    emptyState.hidden = total !== 0;
    detailsPinned = false;
    hoveredCard = undefined;
    cards.forEach((card) => {
      const index = visibleCards.indexOf(card);
      card.hidden = index < 0;
      card.removeAttribute("data-flipped");
      card.querySelector(".flavor-front").removeAttribute("aria-hidden");
      card.querySelector(".flavor-back").setAttribute("aria-hidden", "true");
      delete card.dataset.stackOffset;
      if (index >= 0) {
        const offset = (index - current + total + midpoint) % total - midpoint;
        if (Math.abs(offset) <= 2) card.dataset.stackOffset = String(offset);
      }
      if (index === current) card.removeAttribute("aria-hidden");
      else card.setAttribute("aria-hidden", "true");
    });
    if (total === 0) return;
    const title = visibleCards[current].querySelector("h3").textContent;
    position.textContent = `${current + 1} / ${total}`;
    position.setAttribute("aria-label", `${title}, card ${current + 1} of ${total}`);
    updateDetails();
  }

  function filterCards(category, cardToShow) {
    visibleCards = category === "all" ? cards : cards.filter(
      (card) => card.dataset.category === category || card.dataset.sweetness === category
    );
    current = Math.max(0, visibleCards.indexOf(cardToShow));
    for (const button of filterButtons) {
      button.setAttribute("aria-pressed", String(button.dataset.filter === category));
    }
    renderStack();
  }

  function rotateFlavors(direction) {
    const total = visibleCards.length;
    current = (current + direction + total) % total;
    renderStack();
  }

  if (cards.length > 1) {
    flavorList.classList.add("flavor-stack");
    let appliedSearch;
    function applyFlavorLink() {
      appliedSearch = location.search;
      const params = new URLSearchParams(location.search);
      const requestedCard = cards.find((card) => card.dataset.flavor === params.get("flavor"));
      const categoryLink = filterButtons.find((button) => button.dataset.filter === params.get("category"));
      filterCards(requestedCard?.dataset.category || categoryLink?.dataset.filter || "all", requestedCard);
    }

    applyFlavorLink();
    document.addEventListener("click", (event) => {
      const link = event.target.closest('[data-open-flavors], #flavors-and-boosts a[href^="?"]');
      if (!link || event.defaultPrevented || event.button !== 0 ||
          event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      const destination = new URL(link.href);
      if (link.hasAttribute("data-open-flavors")) {
        destination.searchParams.delete("flavor");
        destination.searchParams.delete("category");
      }
      if (destination.href !== location.href) history.pushState(null, "", destination);
      applyFlavorLink();
      document.getElementById("explore-flavors").scrollIntoView();
    });
    window.addEventListener("popstate", () => {
      if (location.search !== appliedSearch) applyFlavorLink();
    });
    flavorFilters.hidden = false;
    for (const button of filterButtons) {
      button.addEventListener("click", () => filterCards(button.dataset.filter, visibleCards[current]));
    }
    details.addEventListener("click", () => {
      detailsPinned = !detailsPinned;
      updateDetails();
    });
    for (const card of cards) {
      card.addEventListener("pointerenter", (event) => {
        if (event.pointerType !== "mouse" || card !== visibleCards[current]) return;
        hoveredCard = card;
        updateDetails();
      });
      card.addEventListener("pointerleave", () => {
        if (hoveredCard !== card) return;
        hoveredCard = undefined;
        updateDetails();
      });
    }
    flavorList.addEventListener("click", (event) => {
      if (swiped) return;
      const card = event.target.closest(".flavor-card[data-stack-offset]");
      if (!card || card.dataset.stackOffset === "0") return;
      rotateFlavors(Number(card.dataset.stackOffset));
    });
    previous.addEventListener("click", () => rotateFlavors(-1));
    next.addEventListener("click", () => rotateFlavors(1));
    flavorList.addEventListener("keydown", (event) => {
      if (event.key !== "ArrowLeft" && event.key !== "ArrowRight") return;
      event.preventDefault();
      rotateFlavors(event.key === "ArrowLeft" ? -1 : 1);
    });
    flavorList.addEventListener("pointerdown", (event) => {
      swiped = false;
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
        swiped = true;
        rotateFlavors(x < 0 ? 1 : -1);
      }
    });
    flavorList.addEventListener("pointercancel", () => {
      swipeStart = undefined;
    });
  }
}

const splashScreen = document.querySelector(".splash-screen");
if (splashScreen) {
  const splashMotion = window.matchMedia("(prefers-reduced-motion: no-preference)");
  let splashFrame = 0;
  let lastProgress;

  function updateSplash() {
    splashFrame = 0;
    if (!splashMotion.matches) return;
    const { top, height } = splashScreen.getBoundingClientRect();
    const progress = Math.max(0, Math.min(1, (window.innerHeight - top) / (window.innerHeight + height)));
    const nextProgress = progress.toFixed(3);
    if (nextProgress === lastProgress) return;
    lastProgress = nextProgress;
    splashScreen.style.setProperty("--soda-progress", nextProgress);
  }

  function scheduleSplashUpdate() {
    if (splashMotion.matches && !splashFrame) splashFrame = window.requestAnimationFrame(updateSplash);
  }

  window.addEventListener("scroll", scheduleSplashUpdate, { passive: true });
  window.addEventListener("resize", scheduleSplashUpdate);
  window.addEventListener("pageshow", scheduleSplashUpdate);
  splashMotion.addEventListener("change", scheduleSplashUpdate);
  scheduleSplashUpdate();
}
