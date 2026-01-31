"""自动更新检查模块

从 GitHub Releases 检查更新，程序启动时自动检测新版本
"""
import json
import os
import sys
import webbrowser
import threading
import tkinter as tk
from tkinter import messagebox
from pathlib import Path

import requests


# GitHub 更新源配置
GITHUB_OWNER = "zaomeng"
GITHUB_REPO = "article-generator"
GITHUB_RELEASE_API = f"https://api.github.com/repos/{GITHUB_OWNER}/{GITHUB_REPO}/releases/latest"


def get_local_version() -> str:
    """读取本地版本号"""
    # 支持打包后和开发环境
    if getattr(sys, 'frozen', False):
        # 打包后的 exe
        base_dir = Path(sys.executable).parent
    else:
        # 开发环境
        base_dir = Path(__file__).parent
    
    version_file = base_dir / "version.txt"
    
    if version_file.exists():
        try:
            with open(version_file, 'r', encoding='utf-8') as f:
                return f.read().strip()
        except:
            pass
    return "0.0.0"


def compare_version(v1: str, v2: str) -> int:
    """
    比较版本号
    返回: 1 if v1 > v2, 0 if v1 == v2, -1 if v1 < v2
    """
    try:
        parts1 = [int(x) for x in v1.split('.')]
        parts2 = [int(x) for x in v2.split('.')]
        
        for i in range(max(len(parts1), len(parts2))):
            p1 = parts1[i] if i < len(parts1) else 0
            p2 = parts2[i] if i < len(parts2) else 0
            
            if p1 > p2:
                return 1
            elif p1 < p2:
                return -1
        
        return 0
    except:
        return 0


def fetch_latest_release() -> dict:
    """从 GitHub 获取最新发布信息"""
    try:
        response = requests.get(GITHUB_RELEASE_API, timeout=15)
        if response.status_code != 200:
            print(f"[更新检查] GitHub API 返回状态码: {response.status_code}")
            return None
        
        data = response.json()
        
        version = data.get('tag_name', '').lstrip('v')
        changelog = data.get('body', '无更新说明')
        assets = data.get('assets', [])
        
        # 优先获取 zip 附件的下载链接
        download_url = None
        for asset in assets:
            if asset.get('name', '').endswith('.zip'):
                download_url = asset.get('browser_download_url')
                break
        
        # 如果没有附件，使用 release 页面
        if not download_url:
            download_url = data.get('html_url', f'https://github.com/{GITHUB_OWNER}/{GITHUB_REPO}/releases')
        
        print(f"[更新检查] 从 GitHub 获取最新版本: v{version}")
        
        return {
            'version': version,
            'changelog': changelog,
            'download_url': download_url
        }
    except requests.exceptions.Timeout:
        print("[更新检查] 请求超时")
        return None
    except Exception as e:
        print(f"[更新检查] 获取更新失败: {e}")
        return None


def show_update_dialog(remote_info: dict, local_version: str):
    """显示更新提示对话框（在主线程中调用）"""
    version = remote_info.get('version', '')
    changelog = remote_info.get('changelog', '无更新说明')
    download_url = remote_info.get('download_url', '')
    
    # 截断过长的更新说明
    if len(changelog) > 500:
        changelog = changelog[:500] + "..."
    
    message = f"发现新版本: v{version}\n当前版本: v{local_version}\n\n更新内容:\n{changelog}\n\n是否打开下载页面？"
    
    # 创建一个临时的 tk 窗口用于显示消息框
    root = tk.Tk()
    root.withdraw()  # 隐藏主窗口
    root.attributes('-topmost', True)  # 置顶
    
    result = messagebox.askyesno("发现新版本", message, parent=root)
    
    if result and download_url:
        webbrowser.open(download_url)
    
    root.destroy()


def check_update_async(callback=None):
    """
    异步检查更新（后台线程）
    
    Args:
        callback: 可选的回调函数，签名 callback(has_update: bool, remote_info: dict)
    """
    def _check():
        try:
            local_version = get_local_version()
            print(f"[更新检查] 本地版本: v{local_version}")
            
            remote_info = fetch_latest_release()
            
            if remote_info:
                remote_version = remote_info.get('version', '0.0.0')
                
                if compare_version(remote_version, local_version) > 0:
                    print(f"[更新检查] 发现新版本: v{remote_version}")
                    
                    if callback:
                        callback(True, remote_info)
                    else:
                        # 默认行为：显示对话框
                        show_update_dialog(remote_info, local_version)
                else:
                    print(f"[更新检查] 当前已是最新版本")
                    if callback:
                        callback(False, None)
            else:
                if callback:
                    callback(False, None)
        except Exception as e:
            print(f"[更新检查] 检查更新时出错: {e}")
            if callback:
                callback(False, None)
    
    thread = threading.Thread(target=_check, daemon=True)
    thread.start()
    return thread


def check_update_on_startup():
    """
    程序启动时检查更新的便捷函数
    
    在后台检查，如果有更新则弹出对话框询问用户
    """
    print("[更新检查] 启动后台更新检查...")
    return check_update_async()


# 命令行测试
if __name__ == '__main__':
    print("=" * 50)
    print("自动更新检查测试")
    print("=" * 50)
    
    local_ver = get_local_version()
    print(f"本地版本: {local_ver}")
    
    print("\n正在检查更新...")
    remote = fetch_latest_release()
    
    if remote:
        print(f"远程版本: {remote['version']}")
        print(f"更新说明: {remote['changelog'][:100]}...")
        print(f"下载链接: {remote['download_url']}")
        
        if compare_version(remote['version'], local_ver) > 0:
            print("\n✓ 有新版本可用！")
        else:
            print("\n✓ 当前已是最新版本")
    else:
        print("无法获取远程版本信息")
