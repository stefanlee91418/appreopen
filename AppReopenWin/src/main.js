import { invoke } from "@tauri-apps/api/core";

const logEl = document.getElementById("log");
const wechatInfoEl = document.getElementById("wechat-info");
const profileListEl = document.getElementById("profile-list");

function log(msg) {
  const line = `[${new Date().toLocaleTimeString()}] ${msg}`;
  logEl.textContent = `${line}\n${logEl.textContent}`.trim();
}

async function refreshWeChat() {
  try {
    const info = await invoke("resolve_wechat");
    wechatInfoEl.textContent = `${info.display_name} · ${info.version}\n${info.exe_path}`;
    return info;
  } catch (e) {
    wechatInfoEl.textContent = `未检测到微信：${e}`;
    return null;
  }
}

async function refreshProfiles() {
  const profiles = await invoke("list_profiles");
  profileListEl.innerHTML = "";

  for (const p of profiles) {
    const li = document.createElement("li");
    const left = document.createElement("div");
    left.innerHTML = `<strong>${p.name}</strong><div class="muted">${p.source_exe}</div>`;

    const tags = document.createElement("div");
    tags.className = "instance-tags";
    for (const inst of p.instances) {
      const tag = document.createElement("span");
      tag.className = "tag";
      tag.textContent = inst.display_name;
      tags.appendChild(tag);
    }
    left.appendChild(tags);

    const actions = document.createElement("div");
    const openBtn = document.createElement("button");
    openBtn.textContent = "新建分身";
    openBtn.addEventListener("click", async () => {
      try {
        const inst = await invoke("create_instance", { profileId: p.id });
        log(`已启动 ${inst.display_name} (PID ${inst.last_pid ?? "?"})`);
        await refreshProfiles();
      } catch (e) {
        log(`启动失败：${e}`);
      }
    });
    actions.appendChild(openBtn);

    li.appendChild(left);
    li.appendChild(actions);
    profileListEl.appendChild(li);
  }
}

document.getElementById("btn-add-wechat").addEventListener("click", async () => {
  try {
    const profile = await invoke("add_wechat_profile");
    log(`已添加 ${profile.name}`);
    await refreshProfiles();
  } catch (e) {
    log(`添加失败：${e}`);
  }
});

await refreshWeChat();
await refreshProfiles();
