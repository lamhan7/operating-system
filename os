# Multi-Page GUI Version of File System Recovery & Optimization Tool (Enhanced)
# Students:
# 12415395 - Mohsin Nawaz (Group 1, Roll RK24PUA17)
# 12410543 - Sooryanadh Nambiar (Group 1, Roll RK24PUA18)
# 12413383 - Lamhan Anwar Mahmood (Group 1, Roll RK24PUA19)

import tkinter as tk
from tkinter import ttk, messagebox, simpledialog, scrolledtext
import json, os, time, random, math

# ------------------------- Color Theme -------------------------
THEME = {
    "bg": "#1A1A2E",              # dark background
    "panel": "#162447",           # dark panel
    "accent": "#E43F5A",          # neon pink
    "accent2": "#00B7C2",         # cyan
    "accent3": "#F6D743",         # yellow
    "text": "#FFFFFF",             # white text
    "glow": "#FF66CC",             # glow effect
}

FONT_TITLE = ("Century Gothic", 22, "bold")
FONT_SUBTITLE = ("Segoe UI", 12)
FONT_BTN = ("Segoe UI", 11, "bold")
FONT_LOG = ("Consolas", 10)
FONT_ANIM = ("Segoe UI", 16, "bold")

# ------------------------- File System Backend -------------------------
class VirtualDisk:
    def __init__(self, blocks=256, block_size=64):
        self.blocks = blocks
        self.block_size = block_size
        self.data = ["\0" * block_size for _ in range(blocks)]

    def write_block(self, blk, data):
        self.data[blk] = data.ljust(self.block_size, "\0")[:self.block_size]

    def read_block(self, blk):
        return self.data[blk]

class FileSystem:
    def __init__(self):
        self.disk = VirtualDisk()
        self.bitmap = [0] * self.disk.blocks
        self.directory = {}
        self.journal = []

    def save(self, path="fs_state.json"):
        obj = {
            "bitmap": self.bitmap,
            "directory": self.directory,
            "journal": self.journal,
            "disk": self.disk.data,
        }
        with open(path, "w") as f:
            json.dump(obj, f)

    def load(self, path="fs_state.json"):
        if not os.path.exists(path): return False
        with open(path, "r") as f: obj = json.load(f)
        self.bitmap = obj["bitmap"]
        self.directory = obj["directory"]
        self.journal = obj["journal"]
        self.disk.data = obj["disk"]
        return True

    def allocate_block(self):
        for i in range(len(self.bitmap)):
            if self.bitmap[i] == 0:
                self.bitmap[i] = 1
                return i
        raise Exception("Disk Full")

    def free_block(self, blk): self.bitmap[blk] = 0

    def mkfile(self, name):
        if name in self.directory: raise Exception("File exists.")
        self.directory[name] = {"size": 0, "blocks": []}

    def write(self, name, data: bytes):
        if name not in self.directory: raise Exception("No such file.")
        f = self.directory[name]
        for blk in f["blocks"]: self.free_block(blk)
        f["blocks"] = []

        chunks = [data[i:i+self.disk.block_size] for i in range(0, len(data), self.disk.block_size)]
        for chunk in chunks:
            blk = self.allocate_block()
            self.disk.write_block(blk, chunk.decode(errors="ignore"))
            f["blocks"].append(blk)

        f["size"] = len(data)

    def read(self, name):
        if name not in self.directory: raise Exception("Not found.")
        f = self.directory[name]
        out = b""
        for blk in f["blocks"]:
            out += self.disk.read_block(blk).encode()
        return out[:f["size"]]

    def delete(self, name):
        if name not in self.directory: raise Exception("Not found.")
        for blk in self.directory[name]["blocks"]: self.free_block(blk)
        del self.directory[name]

# ------------------------- Main GUI Application -------------------------
class FileSystemGUI:

    def __init__(self, root):
        self.root = root
        self.root.title("File System Recovery & Optimization Tool - Multi Page")
        self.root.geometry("1200x750")
        self.root.configure(bg=THEME["bg"])

        self.fs = FileSystem()

        # Title
        tk.Label(
            root,
            text="FILE SYSTEM RECOVERY & OPTIMIZATION TOOL",
            font=FONT_TITLE,
            fg=THEME["accent"],
            bg=THEME["bg"],
        ).pack(pady=10)

        tk.Label(
            root,
            text="Developers: Mohsin Nawaz | Sooryanadh Nambiar | Lamhan Anwar Mahmood",
            font=FONT_SUBTITLE,
            bg=THEME["bg"],
            fg=THEME["text"],
        ).pack(pady=5)

        # Notebook for multi-page UI
        self.tabs = ttk.Notebook(root)
        self.tabs.pack(expand=True, fill="both", pady=10)

        # Pages
        self.page_home = self.make_home_page()
        self.page_files = self.make_file_page()
        self.page_visual = self.make_visual_page()
        self.page_recovery = self.make_recovery_page()
        self.page_animation = self.make_animation_page()

        self.tabs.add(self.page_home, text="Home")
        self.tabs.add(self.page_files, text="File Manager")
        self.tabs.add(self.page_visual, text="Disk Visualizer")
        self.tabs.add(self.page_recovery, text="Recovery Tools")
        self.tabs.add(self.page_animation, text="Animations")

    # ------------------------- Page 1: HOME -------------------------
    def make_home_page(self):
        frame = tk.Frame(self.tabs, bg=THEME["panel"])
        tk.Label(frame, text="Welcome to the OS Project", font=("Century Gothic", 18),
                 bg=THEME["panel"], fg=THEME["accent2"]).pack(pady=20)
        tk.Label(frame, text="This tool demonstrates file system structure, free space, recovery & optimization.",
                 font=FONT_SUBTITLE, bg=THEME["panel"], fg=THEME["text"]).pack(pady=10)
        return frame

    # ------------------------- Page 2: FILE MANAGER -------------------------
    def make_file_page(self):
        frame = tk.Frame(self.tabs, bg=THEME["panel"])

        btns = tk.Frame(frame, bg=THEME["panel"])
        btns.pack(pady=10)

        actions = [
            ("Init FS", self.init_fs, THEME["accent"]),
            ("Create File", self.mkfile, THEME["accent2"]),
            ("Write", self.write, THEME["accent3"]),
            ("Read", self.read, THEME["accent"]),
            ("Delete", self.delete, "#FF4444"),
        ]

        for t, c, col in actions:
            tk.Button(btns, text=t, bg=col, fg="white", font=FONT_BTN, command=c, width=15).pack(side=tk.LEFT, padx=5)

        tk.Label(frame, text="Directory Structure", font=FONT_SUBTITLE, bg=THEME["panel"], fg=THEME["accent"]).pack(pady=5)

        self.dir_box = scrolledtext.ScrolledText(frame, width=90, height=18, font=FONT_LOG, bg="#222233", fg=THEME["accent3"])
        self.dir_box.pack(pady=10)

        return frame

    # ------------------------- Page 3: DISK VISUALIZER -------------------------
    def make_visual_page(self):
        frame = tk.Frame(self.tabs, bg=THEME["panel"])

        tk.Label(frame, text="Disk Free Space Visualization", font=("Century Gothic", 16),
                 bg=THEME["panel"], fg=THEME["accent2"]).pack(pady=10)

        self.canvas = tk.Canvas(frame, width=1000, height=400, bg="#111122")
        self.canvas.pack(pady=20)

        tk.Button(frame, text="Refresh Visualization", bg=THEME["accent3"], fg="white", font=FONT_BTN, command=self.draw_disk).pack(pady=5)

        return frame

    # ------------------------- Page 4: RECOVERY -------------------------
    def make_recovery_page(self):
        frame = tk.Frame(self.tabs, bg=THEME["panel"])

        tk.Label(frame, text="Recovery & Consistency Tools", font=("Century Gothic", 16),
                 fg=THEME["accent"], bg=THEME["panel"]).pack(pady=15)

        tk.Button(frame, text="Simulate Crash", bg="#FF4444", fg="white", font=FONT_BTN, command=self.crash).pack(pady=5)
        tk.Button(frame, text="Run Recovery", bg=THEME["accent3"], fg="white", font=FONT_BTN, command=self.recover).pack(pady=5)

        return frame

    # ------------------------- Page 5: ANIMATIONS -------------------------
    def make_animation_page(self):
        frame = tk.Frame(self.tabs, bg="#000011")
        tk.Label(frame, text="Live Animations", font=("Century Gothic", 18, "bold"),
                 bg="#000011", fg=THEME["accent"]).pack(pady=10)

        self.anim_canvas = tk.Canvas(frame, width=1000, height=500, bg="#111122")
        self.anim_canvas.pack(pady=20)

        tk.Button(frame, text="Start Animations", bg=THEME["accent2"], fg="white", font=FONT_BTN,
                  command=self.start_animation).pack(pady=5)

        return frame

    # ------------------------- File System Operations -------------------------
    def refresh_dir(self):
        self.dir_box.delete(1.0, tk.END)
        for name, meta in self.fs.directory.items():
            self.dir_box.insert(tk.END, f"{name} → {meta['size']} bytes | Blocks: {meta['blocks']}\n")

    def init_fs(self): self.fs = FileSystem(); self.refresh_dir(); messagebox.showinfo("OK", "File System Initialized")

    def mkfile(self):
        name = simpledialog.askstring("Create", "File name:")
        if not name: return
        try:
            self.fs.mkfile(name)
            self.refresh_dir()
        except Exception as e: messagebox.showerror("Error", str(e))

    def write(self):
        name = simpledialog.askstring("Write", "File name:")
        data = simpledialog.askstring("Data", "Enter content:")
        if not name or data is None: return
        try:
            self.fs.write(name, data.encode())
            self.refresh_dir()
        except Exception as e: messagebox.showerror("Error", str(e))

    def read(self):
        name = simpledialog.askstring("Read", "File name:")
        if not name: return
        try:
            data = self.fs.read(name).decode()
            messagebox.showinfo("Content", data)
        except Exception as e: messagebox.showerror("Error", str(e))

    def delete(self):
        name = simpledialog.askstring("Delete", "File name:")
        if not name: return
        try:
            self.fs.delete(name)
            self.refresh_dir()
        except Exception as e: messagebox.showerror("Error", str(e))

    # ------------------------- Disk Visualizer -------------------------
    def draw_disk(self):
        self.canvas.delete("all")
        x, y = 20, 20
        size = 20
        for i, used in enumerate(self.fs.bitmap):
            color = THEME["accent2"] if used else THEME["accent3"]
            self.canvas.create_rectangle(x, y, x+size, y+size, fill=color)
            x += size + 5
            if x > 950:
                x = 20
                y += size + 5

    # ------------------------- Recovery Tools -------------------------
    def crash(self):
        messagebox.showwarning("Crash", "Disk crash simulated. Bitmap corrupted!")
        for _ in range(10):
            self.fs.bitmap[random.randint(0,255)] = random.randint(0,1)

    def recover(self):
        messagebox.showinfo("Recovery", "Attempting simple recovery...")
        new_bitmap = [0]*256
        for meta in self.fs.directory.values():
            for blk in meta['blocks']:
                new_bitmap[blk] = 1
        self.fs.bitmap = new_bitmap
        messagebox.showinfo("Done", "Recovery completed.")

    # ------------------------- Animations -------------------------
    def start_animation(self):
        self.anim_canvas.delete("all")
        self.angle = 0
        self.anim_items = []
        for i in range(8):
            item = self.anim_canvas.create_oval(450+i*10, 220+i*10, 550-i*10, 320-i*10, outline=THEME["accent2"], width=3)
            self.anim_items.append(item)
        self.animate()

    def animate(self):
        self.angle += 5
        for i, item in enumerate(self.anim_items):
            self.anim_canvas.coords(item, 500-50*math.cos(math.radians(self.angle+i*45)),
                                    250-50*math.sin(math.radians(self.angle+i*45)),
                                    500+50*math.cos(math.radians(self.angle+i*45)),
                                    250+50*math.sin(math.radians(self.angle+i*45)))
        self.root.after(50, self.animate)


# ------------------------- Run GUI -------------------------
root = tk.Tk()
app = FileSystemGUI(root)
root.mainloop()
