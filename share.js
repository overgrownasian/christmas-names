(() => {
	function download(file) {
		const url = URL.createObjectURL(file);
		const link = document.createElement("a");
		link.href = url;
		link.download = file.name;
		document.body.append(link);
		link.click();
		link.remove();
		setTimeout(() => URL.revokeObjectURL(url), 30_000);
	}

	function askForTap(payload) {
		const dialog = document.createElement("dialog");
		dialog.style.cssText = "color:#fff2d4;background:#142e27;border:1px solid #a4d9b8;border-radius:16px;padding:24px;font:17px system-ui;max-width:calc(100vw - 3rem)";
		const title = document.createElement("h2");
		title.textContent = payload.title;
		dialog.setAttribute("aria-labelledby", "share-heading");
		title.id = "share-heading";
		title.style.marginTop = "0";
		dialog.append(title);

		function addButton(label, action) {
			const button = document.createElement("button");
			button.textContent = label;
			button.style.cssText = "font:inherit;color:#102b25;background:#ffca70;border:0;border-radius:8px;padding:10px;margin:3px;cursor:pointer";
			button.onclick = action;
			dialog.append(button);
		}

		addButton("Open share sheet", () => {
			navigator.share(payload).catch((error) => {
				if (error.name !== "AbortError") download(payload.files[0]);
			});
			dialog.close();
		});
		addButton("Download PNG", () => {
			download(payload.files[0]);
			dialog.close();
		});
		addButton("Cancel", () => dialog.close());
		dialog.addEventListener("close", () => dialog.remove(), { once: true });
		document.body.append(dialog);
		dialog.showModal();
	}

	window.copyNorthPoleText = (text, complete) => {
		if (!navigator.clipboard?.writeText) {
			complete(false);
			return;
		}
		navigator.clipboard.writeText(text).then(() => complete(true), () => complete(false));
	};

	window.shareNorthPoleCard = (
		base64,
		filename = "north-pole-gift-card.png",
		title = "Your Secret Santa card",
	) => {
		const bytes = Uint8Array.from(atob(base64), (character) => character.charCodeAt(0));
		const file = new File([bytes], filename, { type: "image/png" });
		const payload = { files: [file], title };

		if (!navigator.canShare?.({ files: [file] })) {
			download(file);
		} else if (navigator.userActivation?.isActive === false) {
			askForTap(payload);
		} else {
			navigator.share(payload).catch((error) => {
				if (error.name === "NotAllowedError") askForTap(payload);
				else if (error.name !== "AbortError") download(file);
			});
		}
	};
})();
