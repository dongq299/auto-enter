#!/usr/bin/env python3
"""Auto Enter — macOS .app GUI for periodic Enter keystroke injection."""
import subprocess
import threading
import time
import tkinter as tk

BG = "#f5f5f7"
FG = "#1a1a1a"
MUTED = "#6e6e73"
ACCENT_OK = "#1aaf5d"
ACCENT_OFF = "#8a8a8a"
ACCENT_ERR = "#d4351c"


def send_enter():
    """Returns (ok, error_message)."""
    try:
        r = subprocess.run(
            ["osascript", "-e",
             'tell application "System Events" to keystroke return'],
            capture_output=True, text=True, timeout=3,
        )
    except Exception as e:
        return False, str(e)[:120]
    if r.returncode != 0:
        msg = (r.stderr or r.stdout or "osascript failed").strip().splitlines()
        return False, (msg[0] if msg else "osascript failed")[:120]
    return True, ""


class App:
    def __init__(self, root):
        self.root = root
        root.title("Auto Enter")
        root.geometry("440x420")
        root.resizable(False, False)
        root.configure(bg=BG)

        self.running = False
        self.interval = 5.0
        self.count = 0
        self.errors = 0
        self.next_fire = None
        self.stop_worker = False
        self.last_error = ""

        self.state_var = tk.StringVar(value="OFF")
        self.interval_var = tk.StringVar(value=self._fmt_interval())
        self.count_var = tk.StringVar(value="0")
        self.errors_var = tk.StringVar(value="0")
        self.countdown_var = tk.StringVar(value="—")
        self.status_var = tk.StringVar(value="ready")

        self._build()

        for seq, fn in [
            ("<space>", self.toggle),
            ("<plus>", lambda: self.adjust(+1.0)),
            ("<equal>", lambda: self.adjust(+1.0)),
            ("<minus>", lambda: self.adjust(-1.0)),
            ("<period>", lambda: self.adjust(+0.1)),
            ("<comma>", lambda: self.adjust(-0.1)),
            ("q", self.quit),
        ]:
            root.bind(seq, lambda e, f=fn: f())
        root.protocol("WM_DELETE_WINDOW", self.quit)

        self.worker = threading.Thread(target=self._loop, daemon=True)
        self.worker.start()
        self._tick()

    def _label(self, parent, text=None, var=None, font=("Helvetica", 12),
               fg=FG, anchor="center"):
        kw = {"bg": BG, "fg": fg, "font": font, "anchor": anchor}
        if var is not None:
            kw["textvariable"] = var
        else:
            kw["text"] = text
        return tk.Label(parent, **kw)

    def _build(self):
        root = self.root
        pad_x = 24

        # STATE
        self.state_label = self._label(
            root, var=self.state_var,
            font=("Helvetica", 36, "bold"), fg=ACCENT_OFF,
        )
        self.state_label.pack(pady=(18, 4))

        # countdown
        self._label(root, text="next input", font=("Helvetica", 11), fg=MUTED).pack()
        self._label(
            root, var=self.countdown_var,
            font=("Menlo", 22, "bold"),
        ).pack(pady=(0, 10))

        # interval row
        row = tk.Frame(root, bg=BG)
        row.pack(pady=(2, 6), fill="x", padx=pad_x)

        self._label(row, text="interval", font=("Helvetica", 11), fg=MUTED,
                    anchor="w").grid(row=0, column=0, sticky="w")
        iv_ctl = tk.Frame(row, bg=BG)
        iv_ctl.grid(row=0, column=1, sticky="e")
        row.columnconfigure(1, weight=1)

        tk.Button(iv_ctl, text="−", width=2,
                  command=lambda: self.adjust(-1.0)).pack(side="left", padx=2)
        tk.Label(iv_ctl, textvariable=self.interval_var, width=7,
                 bg="#ffffff", fg=FG,
                 font=("Menlo", 16, "bold"),
                 relief="solid", bd=1, padx=4, pady=3).pack(side="left", padx=4)
        tk.Button(iv_ctl, text="+", width=2,
                  command=lambda: self.adjust(+1.0)).pack(side="left", padx=2)

        # count + errors row
        ce = tk.Frame(root, bg=BG)
        ce.pack(pady=(8, 6), fill="x", padx=pad_x)

        self._label(ce, text="count", font=("Helvetica", 11), fg=MUTED,
                    anchor="w").grid(row=0, column=0, sticky="w")
        self._label(ce, var=self.count_var, font=("Menlo", 16, "bold"),
                    anchor="e").grid(row=0, column=1, sticky="e")
        ce.columnconfigure(1, weight=1)

        self._label(ce, text="errors", font=("Helvetica", 11), fg=MUTED,
                    anchor="w").grid(row=1, column=0, sticky="w", pady=(4, 0))
        self.errors_label = tk.Label(
            ce, textvariable=self.errors_var,
            bg=BG, fg=FG, font=("Menlo", 16, "bold"), anchor="e",
        )
        self.errors_label.grid(row=1, column=1, sticky="e", pady=(4, 0))

        # toggle button
        self.btn = tk.Button(
            root, text="START   (space)", height=2, width=22,
            command=self.toggle, font=("Helvetica", 14, "bold"),
        )
        self.btn.pack(pady=(14, 6))

        # status line
        self.status_label = tk.Label(
            root, textvariable=self.status_var,
            bg=BG, fg=MUTED, font=("Helvetica", 11),
            wraplength=400, justify="center",
        )
        self.status_label.pack(pady=(2, 2))

        # footer
        self._label(
            root,
            text="space toggle  ·  + / −  ±1s  ·  . / ,  ±0.1s  ·  q quit",
            font=("Helvetica", 10), fg=MUTED,
        ).pack(side="bottom", pady=8)

    def _fmt_interval(self):
        return f"{self.interval:.1f}s"

    def _loop(self):
        while not self.stop_worker:
            if self.running and self.next_fire is not None:
                now = time.monotonic()
                if now >= self.next_fire:
                    ok, err = send_enter()
                    if ok:
                        self.count += 1
                        self.last_error = ""
                    else:
                        self.errors += 1
                        self.last_error = err
                    self.next_fire = now + self.interval
            time.sleep(0.05)

    def _tick(self):
        if self.stop_worker:
            return
        self.count_var.set(str(self.count))
        self.errors_var.set(str(self.errors))
        self.errors_label.config(fg=ACCENT_ERR if self.errors else FG)

        if self.running and self.next_fire:
            remain = max(0.0, self.next_fire - time.monotonic())
            self.countdown_var.set(f"{remain:4.1f}s")
        else:
            self.countdown_var.set("—")

        if self.last_error:
            self.status_var.set(f"⚠ {self.last_error}")
            self.status_label.config(fg=ACCENT_ERR)
        elif self.running:
            self.status_var.set("running — focus the target app to receive Enter")
            self.status_label.config(fg=ACCENT_OK)
        else:
            self.status_var.set("ready — press START, then focus the target app")
            self.status_label.config(fg=MUTED)

        self.root.after(100, self._tick)

    def toggle(self):
        self.running = not self.running
        if self.running:
            self.next_fire = time.monotonic() + self.interval
            self.state_var.set("ON")
            self.state_label.config(fg=ACCENT_OK)
            self.btn.config(text="STOP   (space)")
        else:
            self.next_fire = None
            self.state_var.set("OFF")
            self.state_label.config(fg=ACCENT_OFF)
            self.btn.config(text="START   (space)")

    def adjust(self, delta):
        self.interval = max(0.2, round(self.interval + delta, 1))
        self.interval_var.set(self._fmt_interval())
        if self.running:
            self.next_fire = time.monotonic() + self.interval

    def quit(self):
        self.stop_worker = True
        self.root.destroy()


def main():
    root = tk.Tk()
    App(root)
    root.mainloop()


if __name__ == "__main__":
    main()
