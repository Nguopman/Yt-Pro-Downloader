# Yt pro downloader

##  Overview
Tired of cluttered download folders, confusing command-line arguments, and aggressive YouTube bot-blocks? 

**Yt pro downloader** is an enterprise-grade, modular CLI application built entirely in PowerShell. It serves as an advanced automation engine for `yt-dlp` and `FFmpeg`. Designed for power users, it provides a beautifully color-coded terminal interface that handles massive playlist downloads, metadata routing, and background scheduling without ever breaking a sweat.

## 🌟 Why Choose This Downloader? (Killer Features)
This tool goes far beyond standard downloading. It is packed with advanced functionalities designed for true automation and privacy:

*   🕵️ **Automated Proxy Rotation & Evasion:** Built-in network evasion module. Drop your proxies into a local text file, and the app will automatically inject and rotate them to bypass region locks and network throttling.
*   🌙 **Nightly Background Sync (Set & Forget):** Don't waste your active bandwidth. Simply drop URLs into a `queue.txt` file, and a hidden Windows Scheduled Task will silently wake up at 2:00 AM to process your entire list in the background.
*   🛡️ **Bot-Busting Authentication:** Instantly bypass YouTube's strict "Sign in to confirm you're not a bot" algorithms. The integrated cookie management system securely injects your browser's header cookies directly into the download stream.
*   🗂️ **Pristine File Organization:** Never see a `.vtt`, `.lrc`, or `.webp` file cluttering your media folders again. Smart routing strictly separates raw `.mp4`/`.mp3` files from their associated metadata, sending the latter directly to a dedicated `Assets/` directory.
*   👻 **Detached Background Workers:** Downloading a 100-video playlist? Don't let it hijack your terminal. The app can encode your download task and hand it off to an independent background window, instantly freeing up your main menu for new tasks.
*   ⚡ **Zero-Touch Setup:** No manual installations required. On first launch, the script scans your system and automatically provisions `FFmpeg`, `yt-dlp`, and `Git` via Microsoft's secure `winget` repository.

## ⚙️ Architecture & Under the Hood
Built with professional development standards, this application avoids monolithic scripting in favor of a heavily modularized architecture:

*   **Modular Bootstrapping:** The main entry point (`Yt pro downloader.ps1`) dynamically resolves its root path and dot-sources distinct logic modules (`Config.ps1`, `Network.ps1`, `Download.ps1`, etc.) into the global scope.
*   **Self-Healing Configuration:** Utilizes a strict JSON-based schema (`config.json`) with backward-compatibility patching. Future updates dynamically inject missing keys without overwriting historical user preferences.
*   **Encapsulated Threading:** To prevent UI thread-blocking, background workers utilize Base64-encoded execution arguments (`[Convert]::ToBase64String`) pushed to a separate PowerShell runspace (`Start-Process -EncodedCommand`).

## 📋 Prerequisites
The application operates on a "zero-touch" setup philosophy. The user does not need to manually configure environment variables or download third-party binaries.

*   **OS Environment:** Windows 10 or Windows 11.
*   **Shell:** Windows PowerShell 5.1 (Native) or PowerShell 7+ Core.
*   **Core Dependencies:** `yt-dlp`, `FFmpeg`, and `Git` *(Automatically installed on first run if missing).*

## 🔮 Roadmap & Future Scope
To scale this project further, the following features are targeted for future deployment:

*   **Cross-Platform Portability:** Refactoring path resolution and Task Scheduler dependencies to support native `cron` and `bash` integrations for Linux/macOS execution via PowerShell Core.
*   **Multi-Threading for Batch Lists:** Upgrading the sequential download loop to utilize PowerShell Runspaces (`[runspacefactory]`), allowing multiple batch URLs to be downloaded concurrently and maximizing network bandwidth saturation.
*   **Graphical User Interface (GUI):** Wrapping the backend automation logic in a lightweight WPF (Windows Presentation Foundation) or C# WinForms frontend to completely remove the terminal requirement for non-technical users.
*   **Cloud Storage Hooks:** Implementing post-download trigger scripts to automatically offload media from the local `Downloads/` directory to AWS S3 buckets, Google Drive, or a local NAS via SMB.

## 🤝 Contributing
Contributions, issues, and feature requests are highly welcome! This project is completely open-source and built for the community. If you are a developer looking to optimize the PowerShell logic, add new features from the roadmap, or improve documentation, please feel free to fork the repository, create a feature branch, and submit a pull request. 

---
**Author:** Syed Mohsin Abbas  
**GitHub:** [github.com/Nguopman](https://github.com/Nguopman)  
**LinkedIn:** [linkedin.com/in/syedman1](http://linkedin.com/in/syedman1)
