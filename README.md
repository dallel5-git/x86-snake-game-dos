# x86 Assembly Snake Game

A classic Snake game written in **16-bit x86 Assembly** (DOS `.COM` format) using **VGA Mode 13h** (320×200, 256 colors).

##  Features
* **Direct Video Memory Rendering:** Fast pixel drawing directly to `0A000h`.
* **Interactive UI:** Welcome screen, live score counter, and elapsed time tracker using BIOS clock ticks.
* **Collision System:** Detects screen borders, internal obstacle walls, and self-collision.
* **Smooth Controls:** Arrow keys for movement (prevents 180° reversals) and `ESC` to exit.

##  Controls
* **Space:** Start the game
* **Arrow Keys:** Move (Up, Down, Left, Right)
* **ESC:** Quit

## 🛠️ Build & Run
Assemble with **NASM** and run in **DOSBox**:

```bash
nasm -f bin snake_full.asm -o snake.com
dosbox snake.com
