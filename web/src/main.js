import * as THREE from "three";
import { OrbitControls } from "three/examples/jsm/controls/OrbitControls.js";

// --- Dark-Luxury Palette ---
const COLORS = {
  obsidian: 0x0a0812,
  midnight: 0x150e26,
  slate: 0x261d3a,
  amethyst: 0xb794f6,
  gold: 0xd4af37,
  danger: 0xeb576c,
};

const ROPE_SKINS = {
  default: { primary: 0xb794f6, secondary: 0xd4af37 },
  gold: { primary: 0xd4af37, secondary: 0xffecaa },
  lightning: { primary: 0x78d2ff, secondary: 0xf5faff },
  molten: { primary: 0xffaf2d, secondary: 0xff5c40 },
};

const ZONES = {
  1: { meters: 0, camY: 16, targetY: 10, fog: 0x120b24 },
  2: { meters: 150, camY: 44, targetY: 38, fog: 0x1e1138 },
  3: { meters: 250, camY: 74, targetY: 68, fog: 0x121c38 },
  4: { meters: 350, camY: 104, targetY: 98, fog: 0x251445 },
  5: { meters: 500, camY: 138, targetY: 132, fog: 0x33243b },
};

// --- Scene, Camera, Renderer ---
const canvas = document.getElementById("webgl-canvas");
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: "high-performance" });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.25;

const scene = new THREE.Scene();
scene.background = new THREE.Color(COLORS.obsidian);
scene.fog = new THREE.FogExp2(0x120b24, 0.0085);

const camera = new THREE.PerspectiveCamera(50, window.innerWidth / window.innerHeight, 0.5, 600);
camera.position.set(34, 18, 42);

const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;
controls.dampingFactor = 0.06;
controls.minDistance = 16;
controls.maxDistance = 95;
controls.target.set(0, 12, 0);

// --- Lighting ---
const ambient = new THREE.AmbientLight(0x8874b8, 0.9);
scene.add(ambient);

const keyLight = new THREE.DirectionalLight(0xffdf8e, 1.8);
keyLight.position.set(40, 120, 35);
scene.add(keyLight);

const rimLight = new THREE.DirectionalLight(COLORS.amethyst, 1.4);
rimLight.position.set(-45, 60, -35);
scene.add(rimLight);

// --- 3D Architectural 500m Spiral Tower ---
const towerGroup = new THREE.Group();
scene.add(towerGroup);

const obsidianMat = new THREE.MeshStandardMaterial({
  color: COLORS.slate,
  roughness: 0.45,
  metalness: 0.35,
});

const goldMat = new THREE.MeshStandardMaterial({
  color: COLORS.gold,
  emissive: COLORS.gold,
  emissiveIntensity: 0.55,
  roughness: 0.25,
  metalness: 0.85,
});

const amethystMat = new THREE.MeshStandardMaterial({
  color: COLORS.amethyst,
  emissive: COLORS.amethyst,
  emissiveIntensity: 0.7,
  roughness: 0.2,
  metalness: 0.4,
});

// Obsidian Courtyard Base
const baseDeck = new THREE.Mesh(new THREE.BoxGeometry(36, 1.4, 36), obsidianMat);
baseDeck.position.set(0, -0.7, 0);
towerGroup.add(baseDeck);

const baseTrim = new THREE.Mesh(new THREE.BoxGeometry(36.4, 0.2, 36.4), goldMat);
baseTrim.position.set(0, 0.05, 0);
towerGroup.add(baseTrim);

// Central Spire & Glowing Core
const spireHeight = 136;
const spire = new THREE.Mesh(new THREE.BoxGeometry(4.2, spireHeight, 4.2), obsidianMat);
spire.position.set(0, spireHeight * 0.5, 0);
towerGroup.add(spire);

const core = new THREE.Mesh(new THREE.BoxGeometry(1.1, spireHeight + 10, 1.1), amethystMat);
core.position.set(0, spireHeight * 0.5 + 3, 0);
towerGroup.add(core);

// 50 Ascending Spiral Ledges (0m -> 500m)
const TOTAL_STAGES = 50;
const SPIRAL_RADIUS = 13;
const ledgeGeo = new THREE.BoxGeometry(4.2, 0.7, 4.2);
const trimGeo = new THREE.BoxGeometry(4.35, 0.12, 4.35);

for (let i = 1; i <= TOTAL_STAGES; i++) {
  const angle = i * 0.48;
  const y = i * 2.65;
  const x = Math.cos(angle) * SPIRAL_RADIUS;
  const z = Math.sin(angle) * SPIRAL_RADIUS;

  const ledge = new THREE.Mesh(ledgeGeo, obsidianMat);
  ledge.position.set(x, y, z);
  ledge.rotation.y = -angle;
  towerGroup.add(ledge);

  const trim = new THREE.Mesh(trimGeo, i % 5 === 0 ? goldMat : amethystMat);
  trim.position.set(x, y + 0.36, z);
  trim.rotation.y = -angle;
  towerGroup.add(trim);
}

// 500m Champagne Gold Summit Pedestal + Floating Crown
const summitY = TOTAL_STAGES * 2.65 + 2.5;
const summitPad = new THREE.Mesh(new THREE.CylinderGeometry(11, 12, 1.4, 8), obsidianMat);
summitPad.position.set(0, summitY, 0);
towerGroup.add(summitPad);

const summitRing = new THREE.Mesh(new THREE.TorusGeometry(11.2, 0.22, 12, 48), goldMat);
summitRing.rotation.x = Math.PI / 2;
summitRing.position.set(0, summitY + 0.75, 0);
towerGroup.add(summitRing);

const crown = new THREE.Mesh(new THREE.TorusGeometry(2.6, 0.45, 16, 32), goldMat);
crown.position.set(0, summitY + 5, 0);
towerGroup.add(crown);

const summitLight = new THREE.PointLight(COLORS.gold, 40, 55);
summitLight.position.set(0, summitY + 6, 0);
towerGroup.add(summitLight);

// --- Animated 3D Elastic Tether Arc Showcase ---
const tetherCurve = new THREE.CatmullRomCurve3([
  new THREE.Vector3(13, 18, 0),
  new THREE.Vector3(10.5, 13.5, 5.5),
  new THREE.Vector3(7.5, 10.2, 9.5),
]);
const tetherGeo = new THREE.TubeGeometry(tetherCurve, 32, 0.24, 10, false);
const tetherMat = new THREE.MeshStandardMaterial({
  color: ROPE_SKINS.default.primary,
  emissive: ROPE_SKINS.default.primary,
  emissiveIntensity: 1.4,
  roughness: 0.2,
});
const tetherMesh = new THREE.Mesh(tetherGeo, tetherMat);
towerGroup.add(tetherMesh);

// Atmospheric Rising Starlight / Amethyst Particles
const particleCount = 420;
const positions = new Float32Array(particleCount * 3);
for (let i = 0; i < particleCount; i++) {
  positions[i * 3] = (Math.random() - 0.5) * 90;
  positions[i * 3 + 1] = Math.random() * 155;
  positions[i * 3 + 2] = (Math.random() - 0.5) * 90;
}
const particleGeo = new THREE.BufferGeometry();
particleGeo.setAttribute("position", new THREE.BufferAttribute(positions, 3));
const particleMat = new THREE.PointsMaterial({
  color: COLORS.amethyst,
  size: 0.55,
  transparent: true,
  opacity: 0.72,
});
const particles = new THREE.Points(particleGeo, particleMat);
scene.add(particles);

// --- Interactive UI Controls ---
let desiredTargetY = ZONES[1].targetY;
let desiredCamY = ZONES[1].camY;
let desiredFogColor = new THREE.Color(ZONES[1].fog);
let isTransitioning = false;

const readoutEl = document.getElementById("live-zone-readout");
const zoneBtns = document.querySelectorAll(".zone-btn");
zoneBtns.forEach((btn) => {
  btn.addEventListener("click", () => {
    const zId = Number(btn.dataset.zone);
    const cfg = ZONES[zId];
    if (!cfg) return;
    zoneBtns.forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    desiredTargetY = cfg.targetY;
    desiredCamY = cfg.camY;
    desiredFogColor.setHex(cfg.fog);
    isTransitioning = true;
    if (readoutEl) readoutEl.textContent = `${cfg.meters}m`;
  });
});

const swatches = document.querySelectorAll(".swatch");
swatches.forEach((sw) => {
  sw.addEventListener("click", () => {
    const skin = ROPE_SKINS[sw.dataset.skin];
    if (!skin) return;
    swatches.forEach((s) => s.classList.remove("active"));
    sw.classList.add("active");
    tetherMat.color.setHex(skin.primary);
    tetherMat.emissive.setHex(skin.secondary);
    showToast(`Previewing ${sw.textContent} Rope Skin`);
  });
});

const copyCodeBtn = document.getElementById("copy-code-btn");
const toastEl = document.getElementById("toast");
let toastTimer = null;

function showToast(msg) {
  if (!toastEl) return;
  toastEl.textContent = msg;
  toastEl.classList.add("show");
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => toastEl.classList.remove("show"), 2600);
}

if (copyCodeBtn) {
  copyCodeBtn.addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText("MERCIAN");
      showToast('Creator Code "MERCIAN" copied! Redeem in-game for +250 Coins.');
    } catch {
      showToast('Redeem code "MERCIAN" in-game for +250 Coins!');
    }
  });
}

// --- Render Loop ---
const clock = new THREE.Clock();
function animate() {
  requestAnimationFrame(animate);
  const t = clock.getElapsedTime();

  towerGroup.rotation.y = t * 0.09;
  crown.rotation.y = t * 1.1;
  crown.rotation.x = Math.sin(t * 1.4) * 0.25;
  particles.position.y = (t * 1.8) % 24;

  if (isTransitioning) {
    controls.target.y += (desiredTargetY - controls.target.y) * 0.06;
    camera.position.y += (desiredCamY - camera.position.y) * 0.06;
    scene.fog.color.lerp(desiredFogColor, 0.05);
    if (Math.abs(controls.target.y - desiredTargetY) < 0.2) {
      isTransitioning = false;
    }
  }

  controls.update();
  renderer.render(scene, camera);
}
animate();

window.addEventListener("resize", () => {
  camera.aspect = window.innerWidth / window.innerHeight;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
});
