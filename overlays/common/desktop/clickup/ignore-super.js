// Hyprland passes Super through on workspace binds, and ClickUp's message box types a lone Super in as "Meta".
;for (const type of ["keydown", "keyup"]) {
  window.addEventListener(
    type,
    (event) => {
      if (event.key === "Meta") event.stopImmediatePropagation();
    },
    true,
  );
}
