(() => {
	window.hasNorthPoleRosterEditor = () =>
		(matchMedia("(pointer: coarse)").matches || navigator.maxTouchPoints > 0) &&
		typeof window.HTMLDialogElement?.prototype.showModal === "function";

	window.editNorthPoleRoster = (names, save) => {
		const dialog = document.createElement("dialog");
		dialog.setAttribute("aria-labelledby", "roster-heading");
		dialog.style.cssText = [
			"position:fixed;inset:auto;box-sizing:border-box;margin:0",
			"width:min(calc(100% - 24px),34rem);overflow:auto",
			"padding:16px;border:1px solid #60816b;border-radius:16px",
			"background:#142e27;color:#fff2d4;font:16px system-ui;color-scheme:dark",
		].join(";");

		const form = document.createElement("form");
		form.style.cssText = "display:flex;flex-direction:column;gap:8px;height:100%;min-height:0";
		const heading = document.createElement("label");
		heading.id = "roster-heading";
		heading.htmlFor = "roster-names";
		heading.textContent = "One name per line";
		heading.style.fontWeight = "bold";

		const input = document.createElement("textarea");
		input.id = "roster-names";
		input.value = names;
		input.placeholder = "Maya\nJordan\nSam";
		input.autofocus = true;
		input.spellcheck = false;
		input.autocomplete = "off";
		input.setAttribute("autocapitalize", "words");
		input.style.cssText = [
			"flex:1;min-height:44px;width:100%;box-sizing:border-box",
			"resize:none;font:18px system-ui;color:inherit;background:#0a231c",
			"border:1px solid #60816b;border-radius:8px;padding:8px",
		].join(";");

		const count = document.createElement("output");
		count.setAttribute("for", input.id);
		count.style.cssText = "color:#a4d9b8;margin-right:auto;align-self:center";
		function updateCount() {
			const players = input.value.split("\n").filter((line) => line.trim()).length;
			count.textContent = `${players} ${players === 1 ? "player" : "players"}`;
		}
		input.addEventListener("input", updateCount);
		updateCount();

		const controls = document.createElement("div");
		controls.style.cssText = "display:flex;gap:8px;justify-content:flex-end";
		const cancel = document.createElement("button");
		cancel.type = "button";
		cancel.textContent = "Cancel";
		cancel.style.cssText = "min-height:44px;padding:4px 12px;border-radius:8px;font:inherit";
		cancel.addEventListener("click", () => dialog.close());

		const done = document.createElement("button");
		done.type = "submit";
		done.textContent = "Save names";
		done.style.cssText = "min-height:44px;padding:4px 12px;border:0;border-radius:8px;background:#ffca70;color:#102b25;font:inherit";
		controls.append(count, cancel, done);
		form.append(heading, input, controls);
		dialog.append(form);

		const visibleArea = window.visualViewport;
		const previousTouchAction = document.body.style.touchAction;
		function fitAboveKeyboard() {
			const height = visibleArea?.height ?? window.innerHeight;
			const width = visibleArea?.width ?? window.innerWidth;
			dialog.style.height = `${Math.max(0, Math.min(height - 16, 400))}px`;
			dialog.style.width = `${Math.max(0, Math.min(width - 24, 544))}px`;
			dialog.style.top = `${(visibleArea?.offsetTop ?? 0) + 8}px`;
			dialog.style.left = `${(visibleArea?.offsetLeft ?? 0) + width / 2}px`;
			dialog.style.transform = "translateX(-50%)";
		}

		form.addEventListener("submit", (event) => {
			event.preventDefault();
			save(input.value);
			dialog.close();
		});
		dialog.addEventListener("close", () => {
			visibleArea?.removeEventListener("resize", fitAboveKeyboard);
			visibleArea?.removeEventListener("scroll", fitAboveKeyboard);
			window.removeEventListener("resize", fitAboveKeyboard);
			document.body.style.touchAction = previousTouchAction;
			dialog.remove();
			document.querySelector("canvas")?.focus();
		}, { once: true });
		visibleArea?.addEventListener("resize", fitAboveKeyboard);
		visibleArea?.addEventListener("scroll", fitAboveKeyboard);
		window.addEventListener("resize", fitAboveKeyboard);
		document.body.append(dialog);
		fitAboveKeyboard();
		dialog.showModal();
		document.body.style.touchAction = "auto";
	};
})();
