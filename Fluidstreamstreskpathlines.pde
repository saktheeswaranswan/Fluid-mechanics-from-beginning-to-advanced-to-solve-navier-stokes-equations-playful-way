// ============================================================================
// 3D INTERACTIVE FLUID MECHANICS LABORATORY FOR APDE (ANDROID PROCESSING)
// Features:
// - Screen 1/5: 3D Flow Lines (Stream, Path, Streak, Timeline) + Tangent Vectors
//             + Movable Inlet Boundary Plane Seed Sliders & Multi-Point Grid
//             + "1 LINE: S+L" Button proving Streamline = Pathline = Streakline
//               in Steady Laminar Flow
// - Screen 2/5: 3D Converging-Diverging Streamtube, Streamlines & Flow Volume
// - Screen 3/5: Cylinder Cross-Flow Separation, Wake & Von Karman Vortex Tubes
// - Screen 4/5: True Transparent 3D Pipe (Plastic, Copper, Metal) with:
//             * Layer-by-Layer Segmented Water Flow from Beginning to End
//             * 3D Revolved Paraboloid Velocity Surface (Toggleable "3D Paraboloid")
//               & Moving Wall-to-Wall Velocity Profile u(r,t)
//             * Layer-by-Layer Shear Stress tau(r), Viscosity & HGL/EGL
// - Screen 5/5: Flowing Water Whirlpool & Submerged Vortex + Land Tornado
//             Between 3D Urban Buildings with Cross-Section Velocity Contours
//             & Tangential Contour Velocity Vectors
// - Flow Regime Controls: STEADY | UNSTEADY | LAMINAR | TURBULENT + Re Slider
// ============================================================================

int currentScreen = 0;
final int TOTAL_SCREENS = 5;

// Flow regime states
boolean waterFlowOn = true;
boolean isSteady = true;            // STEADY vs UNSTEADY
float reynoldsNumber = 1000.0;      // Re: 200 to 10000 (<2000 Laminar, >4000 Turbulent)
boolean allBoundaryPoints = false;  // Single movable seed vs 9-point boundary plane grid
boolean unifySteadyLines = false;   // When true (Steady + Laminar): Stream = Path = Streak = 1 exact line

// Screen 4 Pipe Materials: 0 = PLASTIC (PVC), 1 = COPPER, 2 = METAL (STEEL/IRON)
final int PIPE_PLASTIC = 0;
final int PIPE_COPPER  = 1;
final int PIPE_METAL   = 2;
int pipeMaterial = PIPE_PLASTIC;

float simTime = 0.0;
float lastMillis = 0.0;
float pipeLayerPhase = 0.0;         // Advances smoothly with waterFlowOn for moving layer segments

// 3D Camera orbit & zoom
float rotX = -0.24;
float rotY = 0.34;
float zoomFactor = 1.0;
boolean touchStartedOnUI = false;
int activeSlider = 0; // 0=None, 1=SeedY/RadialProbe/SectionCut, 2=SeedZ/CoreRadius, 3=Reynolds

// Boundary Plane Seed Coordinates (x = -220 inlet plane)
final float BOUNDARY_X = -220.0;
float seedY = 0.0;   // -95 to +95 (Radial probe r/R on Screen 4; Section Cut Height on Screen 5)
float seedZ = 0.0;   // -95 to +95 (Vortex Core Radius scale on Screen 5)

// Screen 1 Layer Toggles
boolean s1TangentVec = true;
boolean s1FieldVec   = false;
boolean s1Streamline = true;
boolean s1Pathline   = true;
boolean s1Streakline = true;
boolean s1Timeline   = true;
boolean s1Water      = true;

// Screen 2 (3D Streamtube) Layer Toggles
boolean s2TubeWall      = true;
boolean s2InternalLines = true;
boolean s2FlowVolume    = true;
boolean s2TangentVec    = true;

// Screen 3 (Cylinder Wake & Vortex Tubes) Layer Toggles
boolean s3CylinderWake = true;
boolean s3VortexTubes  = true;
boolean s3Separation   = true;
boolean s3Vectors      = true;

// Screen 4 (Pipe Velocity Profile, 3D Paraboloid, Shear Stress, Viscosity & HGL/EGL)
boolean s4PipeProfile  = true;
boolean s4Paraboloid3D = true;
boolean s4ShearStress  = true;
boolean s4ViscGrad     = true;
boolean s4HGLEGL       = true;
boolean s4FlowNetBL    = false;

// Screen 5 (Whirlpool, Water Vortex, Tornado Between Buildings & Contour Vectors)
boolean s5Whirlpool   = true;
boolean s5WaterVortex = true;
boolean s5Tornado     = true;
boolean s5Buildings   = true;
boolean s5Contours    = true;

// Multi-Seed Sources on Inlet Boundary Plane
SeedSource primarySeed;
ArrayList<SeedSource> gridSeeds = new ArrayList<SeedSource>();

// Ambient water & Timeline particles (Screen 1)
ArrayList<WaterParticle> waterParticles = new ArrayList<WaterParticle>();
ArrayList<TimelineParticle> timelineParticles = new ArrayList<TimelineParticle>();
float streakSpawnTimer = 0;
float timelineSpawnTimer = 0;

// Screen 2 Streamtube volumetric particles & fluid volume slug
ArrayList<TubeParticle> tubeParticles = new ArrayList<TubeParticle>();
float volumeSlugX = -210.0;

// Screen 3 Wake particles
ArrayList<WakeParticle> wakeParticles = new ArrayList<WakeParticle>();

// Screen 4 Pipe fluid particles
ArrayList<PipeParticle> pipeParticles = new ArrayList<PipeParticle>();

// Screen 5 Flowing Water Channel & Tornado Debris particles
ArrayList<ChannelWaterParticle> channelParticles = new ArrayList<ChannelWaterParticle>();
ArrayList<TornadoDebrisParticle> tornadoDebris = new ArrayList<TornadoDebrisParticle>();

// Sliders
UISlider sliderSeedY;
UISlider sliderSeedZ;
UISlider sliderRe;

// Global UI Buttons
UIButton btnSteady;
UIButton btnUnsteady;
UIButton btnLaminar;
UIButton btnTurbulent;

UIButton btnWaterToggle;
UIButton btnUnifySteadyLam;
UIButton btnAllPointsToggle;
UIButton btnResetView;

UIButton btnPrevScreen;
UIButton btnNextScreen;

// Screen 4 Pipe Material Buttons
UIButton btnPipePlastic;
UIButton btnPipeCopper;
UIButton btnPipeMetal;

// Screen-specific top layer toggle buttons
ArrayList<UIButton> subButtons = new ArrayList<UIButton>();

void setup() {
  fullScreen(P3D);
  smooth();
  orientation(PORTRAIT);
  lastMillis = millis();
  initSimulation();
  buildUI();
}

void initSimulation() {
  simTime = 0;
  pipeLayerPhase = 0;
  volumeSlugX = -210.0;
  waterParticles.clear();
  timelineParticles.clear();
  tubeParticles.clear();
  wakeParticles.clear();
  pipeParticles.clear();
  channelParticles.clear();
  tornadoDebris.clear();
  gridSeeds.clear();

  // Primary movable seed on Inlet Boundary Plane
  primarySeed = new SeedSource(BOUNDARY_X, seedY, seedZ, true);

  // 8 surrounding boundary plane seeds for "ALL BOUNDARY PTS" mode
  float[] yCoords = {-70, 0, 70};
  float[] zCoords = {-70, 0, 70};
  for (int iy = 0; iy < yCoords.length; iy++) {
    for (int iz = 0; iz < zCoords.length; iz++) {
      if (iy == 1 && iz == 1) continue;
      gridSeeds.add(new SeedSource(BOUNDARY_X, yCoords[iy], zCoords[iz], false));
    }
  }

  // Ambient 3D water particles (Screen 1)
  for (int i = 0; i < 140; i++) {
    waterParticles.add(new WaterParticle(
      random(-220, 220),
      random(-100, 100),
      random(-100, 100)
    ));
  }

  // Timeline rake on boundary plane
  spawnTimelineRake();

  // Screen 2 Streamtube volumetric water particles
  for (int i = 0; i < 240; i++) {
    tubeParticles.add(new TubeParticle(
      random(-220, 220),
      sqrt(random(0.02, 0.96)),
      random(TWO_PI),
      random(TWO_PI)
    ));
  }

  // Screen 3 Wake particles
  for (int i = 0; i < 110; i++) {
    wakeParticles.add(new WakeParticle(random(-220, 220), random(-95, 95), random(-60, 60)));
  }

  // Screen 4 Pipe flow fluid particles across full wall-to-wall diameter
  for (int i = 0; i < 220; i++) {
    pipeParticles.add(new PipeParticle(
      random(-210, 210),
      random(-0.95, 0.95),
      random(-0.82, 0.82),
      random(TWO_PI)
    ));
  }

  // Screen 5 Flowing Water Channel particles (left domain: x in [-220, -20], z in [-115, 115])
  for (int i = 0; i < 220; i++) {
    channelParticles.add(new ChannelWaterParticle(
      random(-218, -22),
      random(22, 82),
      random(-115, 115)
    ));
  }

  // Screen 5 Tornado Debris & Dust particles (right domain between buildings: x around +100)
  for (int i = 0; i < 160; i++) {
    tornadoDebris.add(new TornadoDebrisParticle(
      random(6, 58),
      random(TWO_PI),
      random(-115, 22)
    ));
  }

  if (unifySteadyLines) {
    populateUnifiedSteadyLaminarLines();
  }
}

void spawnTimelineRake() {
  timelineParticles.clear();
  int count = 13;
  for (int i = 0; i < count; i++) {
    float yPos = map(i, 0, count - 1, -92, 92);
    timelineParticles.add(new TimelineParticle(BOUNDARY_X, yPos, seedZ));
  }
}

void updateSeedOrigins() {
  primarySeed.setOrigin(BOUNDARY_X, seedY, seedZ);
  if (unifySteadyLines && isSteady && reynoldsNumber < 2000) {
    primarySeed.populateSteadyLaminarLine();
  }
  spawnTimelineRake();
}

void resetAllTrails() {
  primarySeed.reset();
  for (SeedSource gs : gridSeeds) {
    gs.reset();
  }
  if (unifySteadyLines && isSteady && reynoldsNumber < 2000) {
    populateUnifiedSteadyLaminarLines();
  }
  spawnTimelineRake();
}

void populateUnifiedSteadyLaminarLines() {
  primarySeed.populateSteadyLaminarLine();
  for (SeedSource gs : gridSeeds) {
    gs.populateSteadyLaminarLine();
  }
}

// ============================================================================
// UI LAYOUT (RESPONSIVE FOR PORTRAIT & LANDSCAPE ANDROID)
// ============================================================================
void buildUI() {
  float pad = width * 0.020;
  float hRow = height * 0.044;

  // 1. Boundary Plane Seed Y / Pipe Probe / Section Cut & Seed Z / Core Radius Sliders
  float ySliderRow = height * 0.722;
  float wHalf = (width - pad * 3) * 0.5;
  sliderSeedY = new UISlider(pad, ySliderRow, wHalf, hRow, "Boundary Seed Y", -95, 95, seedY, color(0, 210, 245));
  sliderSeedZ = new UISlider(pad * 2 + wHalf, ySliderRow, wHalf, hRow, "Boundary Seed Z", -95, 95, seedZ, color(120, 235, 140));

  // 2. Reynolds Number (Re) Slider
  float yReRow = height * 0.774;
  sliderRe = new UISlider(pad, yReRow, width - pad * 2, hRow, "Reynolds No (Re)", 200, 10000, reynoldsNumber, color(255, 185, 45));

  // 3. Flow Regime Buttons: STEADY | UNSTEADY | LAMINAR | TURBULENT
  float yRegimeRow = height * 0.828;
  float w4 = (width - pad * 5) / 4.0;
  btnSteady    = new UIButton(pad, yRegimeRow, w4, hRow, "STEADY", isSteady, color(55, 215, 130));
  btnUnsteady  = new UIButton(pad * 2 + w4, yRegimeRow, w4, hRow, "UNSTEADY", !isSteady, color(255, 165, 45));
  btnLaminar   = new UIButton(pad * 3 + w4 * 2, yRegimeRow, w4, hRow, "LAMINAR", reynoldsNumber < 2000, color(60, 195, 255));
  btnTurbulent = new UIButton(pad * 4 + w4 * 3, yRegimeRow, w4, hRow, "TURBULENT", reynoldsNumber > 4000, color(255, 85, 95));

  // 4. Water Flow | 1 Line (Steady Laminar) | All Boundary Points | Reset 3D
  float yActionRow = height * 0.882;
  btnWaterToggle     = new UIButton(pad, yActionRow, w4, hRow, "WATER: ON", waterFlowOn, color(0, 185, 235));
  btnUnifySteadyLam  = new UIButton(pad * 2 + w4, yActionRow, w4, hRow, "1 LINE: S+L", unifySteadyLines, color(255, 215, 50));
  btnAllPointsToggle = new UIButton(pad * 3 + w4 * 2, yActionRow, w4, hRow, "ALL PTS: OFF", allBoundaryPoints, color(225, 105, 250));
  btnResetView       = new UIButton(pad * 4 + w4 * 3, yActionRow, w4, hRow, "RESET 3D", false, color(120, 135, 160));

  // 5. Screen Navigation Buttons
  float yNavRow = height * 0.936;
  btnPrevScreen = new UIButton(pad, yNavRow, wHalf, hRow * 1.08, "< PREV SCREEN", false, color(90, 110, 140));
  btnNextScreen = new UIButton(pad * 2 + wHalf, yNavRow, wHalf, hRow * 1.08, "NEXT SCREEN >", true, color(40, 165, 115));

  // 6. Screen 4 Pipe Material Buttons (Plastic | Copper | Metal)
  float matY = height * 0.148;
  float matH = height * 0.038;
  float w3 = (width - pad * 4) / 3.0;
  btnPipePlastic = new UIButton(pad, matY, w3, matH, "1. PLASTIC (PVC)", pipeMaterial == PIPE_PLASTIC, color(65, 215, 250));
  btnPipeCopper  = new UIButton(pad * 2 + w3, matY, w3, matH, "2. COPPER PIPE", pipeMaterial == PIPE_COPPER, color(240, 145, 80));
  btnPipeMetal   = new UIButton(pad * 3 + w3 * 2, matY, w3, matH, "3. METAL (IRON)", pipeMaterial == PIPE_METAL, color(175, 190, 210));

  buildSubButtons();
}

void buildSubButtons() {
  subButtons.clear();
  float pad = width * 0.013;
  float subY = height * 0.100;
  float subH = height * 0.041;

  if (currentScreen == 0) {
    String[] labels = {"Tangent V", "Field V", "Stream", "Path", "Streak", "Timeline", "Water"};
    boolean[] states = {s1TangentVec, s1FieldVec, s1Streamline, s1Pathline, s1Streakline, s1Timeline, s1Water};
    color[] cols = {
      color(255, 145, 45),
      color(0, 195, 255),
      color(255, 225, 45),
      color(255, 75, 75),
      color(60, 235, 115),
      color(235, 90, 245),
      color(85, 165, 255)
    };
    float bw = (width - pad * (labels.length + 1)) / labels.length;
    for (int i = 0; i < labels.length; i++) {
      subButtons.add(new UIButton(pad + i * (bw + pad), subY, bw, subH, labels[i], states[i], cols[i]));
    }
  } else if (currentScreen == 1) {
    String[] labels = {"Tube Wall", "Streamlines", "Flow Volume", "Tangent V"};
    boolean[] states = {s2TubeWall, s2InternalLines, s2FlowVolume, s2TangentVec};
    color[] cols = {
      color(0, 205, 235),
      color(255, 225, 50),
      color(65, 185, 255),
      color(255, 130, 50)
    };
    float bw = (width - pad * (labels.length + 1)) / labels.length;
    for (int i = 0; i < labels.length; i++) {
      subButtons.add(new UIButton(pad + i * (bw + pad), subY, bw, subH, labels[i], states[i], cols[i]));
    }
  } else if (currentScreen == 2) {
    String[] labels = {"Cylinder Wake", "Vortex Tubes", "Separation", "Vectors"};
    boolean[] states = {s3CylinderWake, s3VortexTubes, s3Separation, s3Vectors};
    color[] cols = {
      color(90, 195, 255),
      color(210, 90, 255),
      color(255, 165, 50),
      color(70, 220, 140)
    };
    float bw = (width - pad * (labels.length + 1)) / labels.length;
    for (int i = 0; i < labels.length; i++) {
      subButtons.add(new UIButton(pad + i * (bw + pad), subY, bw, subH, labels[i], states[i], cols[i]));
    }
  } else if (currentScreen == 3) {
    String[] labels = {"Pipe u(r)", "3D Paraboloid", "Shear tau", "Visc/Grad", "HGL/EGL", "FlowNet/BL"};
    boolean[] states = {s4PipeProfile, s4Paraboloid3D, s4ShearStress, s4ViscGrad, s4HGLEGL, s4FlowNetBL};
    color[] cols = {
      color(0, 225, 255),
      color(255, 215, 65),
      color(255, 85, 95),
      color(255, 165, 50),
      color(90, 235, 145),
      color(195, 115, 255)
    };
    float bw = (width - pad * (labels.length + 1)) / labels.length;
    for (int i = 0; i < labels.length; i++) {
      subButtons.add(new UIButton(pad + i * (bw + pad), subY, bw, subH, labels[i], states[i], cols[i]));
    }
  } else if (currentScreen == 4) {
    String[] labels = {"Whirlpool", "Water Vortex", "Tornado", "Buildings", "Contour Vec"};
    boolean[] states = {s5Whirlpool, s5WaterVortex, s5Tornado, s5Buildings, s5Contours};
    color[] cols = {
      color(0, 220, 255),
      color(65, 165, 255),
      color(235, 120, 255),
      color(255, 185, 65),
      color(80, 240, 140)
    };
    float bw = (width - pad * (labels.length + 1)) / labels.length;
    for (int i = 0; i < labels.length; i++) {
      subButtons.add(new UIButton(pad + i * (bw + pad), subY, bw, subH, labels[i], states[i], cols[i]));
    }
  }
}

void draw() {
  float now = millis();
  float dt = constrain((now - lastMillis) / 1000.0, 0.0, 0.05);
  lastMillis = now;

  // Keep unifySteadyLines strictly synced with Steady + Laminar condition
  if (unifySteadyLines && (!isSteady || reynoldsNumber >= 2000)) {
    unifySteadyLines = false;
  }

  if (waterFlowOn) {
    simTime += dt;
    float pulseRate = isSteady ? 1.0 : (1.0 + 0.38 * sin(2.6 * simTime));
    pipeLayerPhase += dt * 135.0 * pulseRate;
    updatePhysics(dt);
  }

  background(12, 18, 28);

  lights();
  ambientLight(105, 115, 135);
  directionalLight(215, 230, 255, -0.4, 0.7, -0.6);

  pushMatrix();
  float yCenter = (currentScreen == 3) ? height * 0.445 : ((currentScreen == 4) ? height * 0.435 : height * 0.415);
  translate(width * 0.5, yCenter, 0);
  float baseScale = (min(width, height) / 620.0) * zoomFactor;
  scale(baseScale);
  rotateX(rotX);
  rotateY(rotY);

  drawAxesHelper();

  if (currentScreen == 0) {
    renderScreen1_FundamentalLines();
  } else if (currentScreen == 1) {
    renderScreen2_StreamtubeAndFlowVolume();
  } else if (currentScreen == 2) {
    renderScreen3_CylinderAndVortexTubes();
  } else if (currentScreen == 3) {
    renderScreen4_PipeVelocityShearViscosity();
  } else if (currentScreen == 4) {
    renderScreen5_WhirlpoolVortexTornado();
  }
  popMatrix();

  drawHUD();
}

// ============================================================================
// PIPE HYDRAULICS & MATERIAL PHYSICS (PLASTIC, COPPER, METAL PIPE)
// ============================================================================
float getTurbulenceIntensity() {
  return constrain((reynoldsNumber - 2000.0) / 8000.0, 0.0, 1.0);
}

float getPipeRoughnessMM() {
  if (pipeMaterial == PIPE_PLASTIC) return 0.0015; // Smooth PVC / HDPE
  if (pipeMaterial == PIPE_COPPER)  return 0.0050; // Drawn Copper tubing
  return 0.1500;                                   // Commercial Steel / Cast Iron Metal pipe
}

String getPipeMaterialName() {
  if (pipeMaterial == PIPE_PLASTIC) return "PLASTIC (PVC)";
  if (pipeMaterial == PIPE_COPPER)  return "COPPER PIPE";
  return "METAL (STEEL/IRON)";
}

float getDarcyFrictionFactor(float re) {
  float D_mm = 50.0;
  float relRough = getPipeRoughnessMM() / D_mm;

  float fLam = 64.0 / max(200.0, min(re, 2000.0));
  if (re <= 2000.0) return fLam;

  float reTurb = max(4000.0, re);
  float denom = log(relRough / 3.7 + 5.74 / pow(reTurb, 0.9)) / log(10.0);
  float fTurb = 0.25 / (denom * denom);

  if (re >= 4000.0) return fTurb;
  float blend = (re - 2000.0) / 2000.0;
  return lerp(fLam, fTurb, blend);
}

float getPipeMeanVelocityMS() {
  float rho = 998.0;
  float mu = 0.001002;
  float D = 0.05;
  return (reynoldsNumber * mu) / (rho * D);
}

float getWallShearStressPa() {
  float rho = 998.0;
  float V = getPipeMeanVelocityMS();
  float f = getDarcyFrictionFactor(reynoldsNumber);
  return (f / 8.0) * rho * V * V;
}

// Parabolic laminar profile reference: u_lam(r) / U_max = 1 - (r/R)^2
float getPipeLaminarParabolicRatio(float rNorm) {
  float rAbs = constrain(abs(rNorm), 0.0, 1.0);
  if (rAbs >= 1.0) return 0.0;
  return 1.0 - rAbs * rAbs;
}

// 2D Cross-Sectional Pipe Velocity Profile u(r, t) / U_max
float getPipeVelocityRatio(float rNorm, float stationPhase) {
  float rAbs = constrain(abs(rNorm), 0.0, 1.0);
  if (rAbs >= 1.0) return 0.0;

  float turb = getTurbulenceIntensity();
  float uLam = getPipeLaminarParabolicRatio(rAbs);

  float nExp = (pipeMaterial == PIPE_PLASTIC) ? 7.2 : ((pipeMaterial == PIPE_COPPER) ? 6.5 : 5.0);
  float uTurbMean = pow(max(0.0, 1.0 - rAbs), 1.0 / nExp);

  float uBase = lerp(uLam, uTurbMean, turb);

  if (!isSteady) {
    uBase *= (1.0 + 0.24 * sin(2.6 * simTime - 0.15 * stationPhase));
  }

  float uNoise = 0.0;
  if (turb > 0.001) {
    float wallDamping = sin(PI * (1.0 - rAbs));
    float roughGain = (pipeMaterial == PIPE_PLASTIC) ? 0.85 : ((pipeMaterial == PIPE_COPPER) ? 1.0 : 1.28);
    float amp = 0.24 * turb * roughGain * wallDamping;
    float w1 = sin(13.5 * rNorm + 8.5 * simTime + stationPhase);
    float w2 = 0.65 * cos(23.0 * rNorm - 12.2 * simTime + 1.7 * stationPhase);
    float w3 = 0.45 * sin(37.0 * rNorm + 17.5 * simTime - 0.9 * stationPhase);
    uNoise = amp * (w1 + w2 + w3) * 0.55;
  }

  return max(0.0, uBase + uNoise);
}

// 3D Azimuthal + Radial Pipe Velocity Surface u(r, theta, t) / U_max
float getPipeVelocityRatio3D(float rRad, float theta, float stationPhase) {
  float rAbs = constrain(rRad, 0.0, 1.0);
  if (rAbs >= 1.0) return 0.0;

  float turb = getTurbulenceIntensity();
  float uLam = 1.0 - rAbs * rAbs;

  float nExp = (pipeMaterial == PIPE_PLASTIC) ? 7.2 : ((pipeMaterial == PIPE_COPPER) ? 6.5 : 5.0);
  float uTurbMean = pow(max(0.0, 1.0 - rAbs), 1.0 / nExp);
  float uBase = lerp(uLam, uTurbMean, turb);

  if (!isSteady) {
    uBase *= (1.0 + 0.24 * sin(2.6 * simTime - 0.15 * stationPhase));
  }

  float uNoise = 0.0;
  if (turb > 0.001) {
    float wallDamp = sin(PI * (1.0 - rAbs)) * sin(HALF_PI * rAbs);
    float roughGain = (pipeMaterial == PIPE_PLASTIC) ? 0.85 : ((pipeMaterial == PIPE_COPPER) ? 1.0 : 1.28);
    float amp = 0.22 * turb * roughGain * wallDamp;
    float mode1 = sin(10.0 * rAbs + 3.0 * theta + 8.0 * simTime + stationPhase);
    float mode2 = 0.6 * cos(16.0 * rAbs - 5.0 * theta - 11.0 * simTime);
    uNoise = amp * (mode1 + mode2) * 0.62;
  }

  return max(0.0, uBase + uNoise);
}

// Shear stress distribution tau(r) / tau_w_ref across pipe [-1, +1]
float getNormalizedShearStress(float rNorm) {
  float fRatio = getDarcyFrictionFactor(reynoldsNumber) / 0.032;
  float turb = getTurbulenceIntensity();
  float turbBoost = 1.0 + 1.35 * turb;
  float unsteadyMod = isSteady ? 1.0 : (1.0 + 0.18 * sin(2.6 * simTime));
  float turbJitter = (turb > 0.01) ? (0.08 * turb * rNorm * sin(14.0 * rNorm + 9.0 * simTime)) : 0.0;
  return constrain((rNorm * turbBoost * sqrt(fRatio) * unsteadyMod) + turbJitter, -1.48, 1.48);
}

// Velocity gradient |du/dr| across pipe [-1, +1]
float getNormalizedVelocityGradient(float rNorm) {
  float rAbs = constrain(abs(rNorm), 0.0, 1.0);
  float turb = getTurbulenceIntensity();

  float gradLam = rAbs;
  float sublayerSharpness = 10.0 + (pipeMaterial == PIPE_PLASTIC ? 3.2 : (pipeMaterial == PIPE_COPPER ? 1.6 : 0.0));
  float wallSublayer = exp(-(1.0 - rAbs) * sublayerSharpness);
  float gradTurb = 0.12 * rAbs + 1.30 * wallSublayer;
  return lerp(gradLam, gradTurb, turb);
}

// Effective viscosity mu_eff(r) = mu + mu_t(r) across pipe [-1, +1]
float getNormalizedEffectiveViscosity(float rNorm) {
  float rAbs = constrain(abs(rNorm), 0.0, 1.0);
  float turb = getTurbulenceIntensity();

  float muMol = 0.24;
  float roughBoost = (pipeMaterial == PIPE_PLASTIC) ? 0.88 : ((pipeMaterial == PIPE_COPPER) ? 0.98 : 1.18);
  float eddyVisc = turb * roughBoost * 0.94 * (1.0 - pow(rAbs, 3.2)) * (0.65 + 0.55 * sin(PI * rAbs));
  return muMol + max(0.0, eddyVisc);
}

// ============================================================================
// 3D VELOCITY FIELD V(x, y, z, t) FOR SCREENS 1-3
// ============================================================================
PVector getVelocityField(float x, float y, float z, float t) {
  float turb = getTurbulenceIntensity();
  float rNorm = constrain(sqrt(y * y + z * z) / 110.0, 0.0, 0.96);

  float laminarProfile = 1.0 - 0.55 * rNorm * rNorm;
  float turbulentProfile = pow(max(0.05, 1.0 - rNorm), 0.143);
  float profileFactor = lerp(laminarProfile, turbulentProfile, turb);

  float uBase = 112.0 * profileFactor;
  float vBase, wBase;

  if (isSteady) {
    vBase = 44.0 * sin(0.016 * x);
    wBase = 36.0 * cos(0.016 * x);
  } else {
    uBase += 22.0 * sin(2.4 * t);
    vBase = 58.0 * sin(0.016 * x - 2.7 * t);
    wBase = 46.0 * cos(0.016 * x - 2.7 * t);
  }

  float uPrime = 0.0;
  float vPrime = 0.0;
  float wPrime = 0.0;
  if (turb > 0.001) {
    float amp = 68.0 * turb;
    uPrime = amp * 0.45 * sin(0.055 * y + 5.2 * t) * cos(0.055 * z - 4.3 * t);
    vPrime = amp * (0.65 * sin(0.048 * x - 5.8 * t + 0.04 * z) + 0.35 * cos(0.085 * y + 7.1 * t));
    wPrime = amp * (0.65 * cos(0.048 * x - 5.4 * t + 0.04 * y) + 0.35 * sin(0.085 * z - 6.7 * t));
  }

  return new PVector(uBase + uPrime, vBase + vPrime, wBase + wPrime);
}

PVector advectRK4(PVector pos, float t, float dt) {
  PVector k1 = getVelocityField(pos.x, pos.y, pos.z, t);
  PVector p2 = PVector.add(pos, PVector.mult(k1, dt * 0.5));
  PVector k2 = getVelocityField(p2.x, p2.y, p2.z, t + dt * 0.5);
  PVector p3 = PVector.add(pos, PVector.mult(k2, dt * 0.5));
  PVector k3 = getVelocityField(p3.x, p3.y, p3.z, t + dt * 0.5);
  PVector p4 = PVector.add(pos, PVector.mult(k3, dt));
  PVector k4 = getVelocityField(p4.x, p4.y, p4.z, t + dt);

  PVector sum = PVector.add(k1, PVector.mult(k2, 2.0));
  sum.add(PVector.mult(k3, 2.0));
  sum.add(k4);
  return PVector.add(pos, PVector.mult(sum, dt / 6.0));
}

void updatePhysics(float dt) {
  float turb = getTurbulenceIntensity();

  // 1. Update ambient water particles
  for (WaterParticle wp : waterParticles) {
    wp.pos = advectRK4(wp.pos, simTime, dt);
    if (wp.pos.x > 220 || abs(wp.pos.y) > 105 || abs(wp.pos.z) > 105) {
      wp.pos.x = BOUNDARY_X;
      wp.pos.y = random(-95, 95);
      wp.pos.z = random(-95, 95);
    }
  }

  // 2. Update Primary Seed & Optional All Boundary Plane Seeds
  streakSpawnTimer += dt;
  boolean spawnStreak = (streakSpawnTimer >= 0.05);
  if (spawnStreak) streakSpawnTimer = 0;

  primarySeed.update(dt, simTime, spawnStreak);
  if (allBoundaryPoints) {
    for (SeedSource gs : gridSeeds) {
      gs.update(dt, simTime, spawnStreak);
    }
  }

  // 3. Update Timeline rake
  timelineSpawnTimer += dt;
  boolean allExited = true;
  for (TimelineParticle tp : timelineParticles) {
    tp.pos = advectRK4(tp.pos, simTime, dt);
    if (tp.pos.x <= 220) {
      allExited = false;
    }
  }
  if (allExited || timelineSpawnTimer > 5.2) {
    timelineSpawnTimer = 0;
    spawnTimelineRake();
  }

  // 4. Update Screen 2 Streamtube volumetric particles & slug
  float baseR = 54.0;
  for (TubeParticle tp : tubeParticles) {
    float rLocal = getStreamtubeRadius(tp.x, simTime);
    float areaRatio = sq(baseR / max(15.0, rLocal));
    float uLocal = 78.0 * areaRatio;

    float lamFactor = 1.42 * (1.0 - 0.68 * tp.radialRatio * tp.radialRatio);
    float turbFactor = pow(max(0.05, 1.0 - tp.radialRatio), 0.143) * 1.15;
    uLocal *= lerp(lamFactor, turbFactor, turb);

    if (!isSteady) {
      uLocal *= (1.0 + 0.30 * sin(2.8 * simTime));
    }
    if (turb > 0.01) {
      uLocal += 32.0 * turb * sin(6.0 * simTime + tp.phase);
      tp.radialRatio = constrain(tp.radialRatio + 0.45 * turb * sin(6.5 * simTime + tp.phase * 2.0) * dt, 0.04, 0.96);
      tp.theta += 2.2 * turb * cos(5.0 * simTime + tp.phase) * dt;
    }

    tp.x += uLocal * dt;
    if (tp.x > 220) {
      tp.x = -220;
      tp.radialRatio = sqrt(random(0.02, 0.96));
      tp.theta = random(TWO_PI);
    }
  }

  float slugR = getStreamtubeRadius(volumeSlugX, simTime);
  float slugAreaRatio = sq(baseR / max(15.0, slugR));
  volumeSlugX += 78.0 * slugAreaRatio * dt;
  if (volumeSlugX > 205) volumeSlugX = -215;

  // 5. Update Screen 3 Cylinder Wake particles
  for (WakeParticle wkp : wakeParticles) {
    wkp.update(dt, simTime, isSteady, turb);
  }

  // 6. Update Screen 4 Pipe Fluid Particles
  for (PipeParticle pp : pipeParticles) {
    float uRatio = getPipeVelocityRatio(pp.rNorm, pp.phase);
    float uPipe = 145.0 * uRatio;
    if (turb > 0.01) {
      pp.rNorm = constrain(pp.rNorm + 0.44 * turb * sin(6.2 * simTime + pp.phase * 1.7) * dt, -0.95, 0.95);
    }
    pp.x += uPipe * dt;
    if (pp.x > 210) {
      pp.x = -210;
      pp.rNorm = random(-0.95, 0.95);
    }
  }

  // 7. Update Screen 5 Channel Water (Whirlpool + Water Vortex) & Tornado Debris
  float coreScale = getScreen5CoreScale();
  float swirlGain = (0.75 + 1.25 * turb) * (isSteady ? 1.0 : (1.0 + 0.30 * sin(2.5 * simTime)));
  for (ChannelWaterParticle cwp : channelParticles) {
    cwp.update(dt, simTime, swirlGain, coreScale, turb);
  }
  for (TornadoDebrisParticle tdp : tornadoDebris) {
    tdp.update(dt, simTime, swirlGain, coreScale, turb);
  }
}

// ============================================================================
// SCREEN 1/5: BOUNDARY BOX, INLET PLANE SLIDERS, TANGENT VECTORS & FLOW LINES
// ============================================================================
void renderScreen1_FundamentalLines() {
  noFill();
  stroke(75, 105, 145, 110);
  strokeWeight(1.3);
  box(440, 210, 210);

  pushMatrix();
  translate(BOUNDARY_X, 0, 0);
  fill(0, 185, 240, 26);
  stroke(0, 215, 255, 180);
  strokeWeight(1.8);
  beginShape(QUADS);
  vertex(0, -105, -105);
  vertex(0,  105, -105);
  vertex(0,  105,  105);
  vertex(0, -105,  105);
  endShape();

  stroke(0, 210, 255, 65);
  strokeWeight(1.0);
  for (float g = -70; g <= 70; g += 35) {
    line(0, g, -105, 0, g, 105);
    line(0, -105, g, 0, 105, g);
  }

  stroke(255, 225, 70, 210);
  strokeWeight(1.6);
  line(0, seedY, -105, 0, seedY, 105);
  line(0, -105, seedZ, 0, 105, seedZ);
  popMatrix();

  if (s1FieldVec) {
    for (float x = -190; x <= 190; x += 76) {
      for (float y = -75; y <= 75; y += 75) {
        for (float z = -75; z <= 75; z += 75) {
          PVector vel = getVelocityField(x, y, z, simTime);
          float mag = vel.mag();
          if (mag > 0.1) {
            PVector dir = vel.copy().normalize().mult(constrain(mag * 0.25, 16, 36));
            drawArrow3D(x, y, z, x + dir.x, y + dir.y, z + dir.z, color(0, 185, 255, 130), 1.5);
          }
        }
      }
    }
  }

  if (s1Water) {
    stroke(90, 175, 255, 140);
    strokeWeight(4.2);
    beginShape(POINTS);
    for (WaterParticle wp : waterParticles) {
      vertex(wp.pos.x, wp.pos.y, wp.pos.z);
    }
    endShape();
  }

  renderSeedSource(primarySeed, true);
  if (allBoundaryPoints) {
    for (SeedSource gs : gridSeeds) {
      renderSeedSource(gs, false);
    }
  }

  if (s1Timeline && timelineParticles.size() > 1) {
    noFill();
    stroke(235, 90, 245);
    strokeWeight(3.4);
    beginShape();
    for (TimelineParticle tp : timelineParticles) {
      vertex(tp.pos.x, tp.pos.y, tp.pos.z);
    }
    endShape();

    for (TimelineParticle tp : timelineParticles) {
      pushMatrix();
      translate(tp.pos.x, tp.pos.y, tp.pos.z);
      fill(245, 130, 255);
      noStroke();
      sphere(4.0);
      popMatrix();
    }
  }
}

void renderSeedSource(SeedSource src, boolean isPrimary) {
  boolean exactOneLine = (unifySteadyLines && isSteady && getTurbulenceIntensity() < 0.01);

  pushMatrix();
  translate(src.origin.x, src.origin.y, src.origin.z);
  fill(isPrimary ? color(255, 230, 80) : color(160, 220, 255));
  noStroke();
  sphere(isPrimary ? 6.5 : 4.2);
  popMatrix();

  // A. Streamline (Yellow) + Exact Local Tangent Velocity Vectors
  if (s1Streamline) {
    noFill();
    stroke(255, 225, 40, isPrimary ? 255 : 185);
    strokeWeight(exactOneLine ? (isPrimary ? 5.6 : 3.4) : (isPrimary ? 3.8 : 2.3));
    beginShape();
    PVector sPos = src.origin.copy();
    float stepSize = 4.5;
    int maxSteps = 105;

    ArrayList<PVector> tangentPts = new ArrayList<PVector>();
    for (int step = 0; step < maxSteps; step++) {
      vertex(sPos.x, sPos.y, sPos.z);
      if (s1TangentVec && step > 0 && step % (isPrimary ? 11 : 18) == 0) {
        tangentPts.add(sPos.copy());
      }
      PVector k1 = getVelocityField(sPos.x, sPos.y, sPos.z, simTime);
      if (k1.magSq() < 0.01) break;
      k1.normalize().mult(stepSize);

      PVector p2 = PVector.add(sPos, PVector.mult(k1, 0.5));
      PVector k2 = getVelocityField(p2.x, p2.y, p2.z, simTime);
      if (k2.magSq() < 0.01) break;
      k2.normalize().mult(stepSize);

      sPos.add(k2);
      if (sPos.x > 220 || abs(sPos.y) > 108 || abs(sPos.z) > 108) break;
    }
    endShape();

    if (s1TangentVec) {
      for (PVector tp : tangentPts) {
        PVector vel = getVelocityField(tp.x, tp.y, tp.z, simTime);
        float mag = vel.mag();
        if (mag > 0.1) {
          float arrowLen = constrain(mag * 0.26, 18, 38) * (isPrimary ? 1.0 : 0.78);
          PVector tDir = vel.copy().normalize().mult(arrowLen);
          color tCol = isPrimary ? color(255, 145, 35) : color(255, 185, 70, 210);
          drawArrow3D(tp.x, tp.y, tp.z, tp.x + tDir.x, tp.y + tDir.y, tp.z + tDir.z, tCol, isPrimary ? 2.3 : 1.6);
        }
      }
    }
  }

  // B. Pathline (Red)
  if (s1Pathline && src.pathHistory.size() > 1) {
    noFill();
    stroke(255, 70, 70, isPrimary ? 255 : 185);
    strokeWeight(isPrimary ? 3.2 : 2.0);
    boolean steadyLam = (isSteady && getTurbulenceIntensity() < 0.01);
    float zOff = exactOneLine ? 0.0 : (steadyLam ? 2.5 : 0.0);
    beginShape();
    for (PVector p : src.pathHistory) {
      vertex(p.x, p.y, p.z + zOff);
    }
    endShape();

    pushMatrix();
    translate(src.pathPos.x, src.pathPos.y, src.pathPos.z);
    fill(255, 65, 65);
    noStroke();
    sphere(isPrimary ? 6.8 : 4.5);
    popMatrix();
  }

  // C. Streakline (Green)
  if (s1Streakline && src.streakList.size() > 1) {
    noFill();
    stroke(55, 240, 115, isPrimary ? 255 : 185);
    strokeWeight(exactOneLine ? (isPrimary ? 1.8 : 1.3) : (isPrimary ? 3.2 : 2.0));
    boolean steadyLam = (isSteady && getTurbulenceIntensity() < 0.01);
    float yOff = exactOneLine ? 0.0 : (steadyLam ? 2.5 : 0.0);
    beginShape();
    for (StreakParticle sp : src.streakList) {
      vertex(sp.pos.x, sp.pos.y + yOff, sp.pos.z);
    }
    endShape();

    stroke(95, 255, 145);
    strokeWeight(isPrimary ? 5.2 : 3.5);
    beginShape(POINTS);
    for (StreakParticle sp : src.streakList) {
      vertex(sp.pos.x, sp.pos.y, sp.pos.z);
    }
    endShape();
  }
}

// ============================================================================
// SCREEN 2/5: 3D STREAMTUBE WITH INTERNAL STREAMLINES, TANGENT VECTORS & VOLUME
// ============================================================================
float getStreamtubeRadius(float x, float t) {
  float baseR = 54.0;
  if (isSteady) {
    float throat = 24.0 * exp(-sq(x / 82.0));
    return baseR - throat;
  } else {
    float throat = 24.0 * exp(-sq(x / 82.0)) * (0.75 + 0.35 * sin(2.8 * t - 0.015 * x));
    return baseR - throat;
  }
}

void renderScreen2_StreamtubeAndFlowVolume() {
  int rings = 32;
  int segs = 26;
  float xMin = -220.0;
  float xMax =  220.0;
  float turb = getTurbulenceIntensity();

  if (s2FlowVolume) {
    noStroke();
    fill(25, 150, 235, 34);
    for (int i = 0; i < rings; i++) {
      float x1 = map(i, 0, rings, xMin, xMax);
      float x2 = map(i + 1, 0, rings, xMin, xMax);
      float r1 = getStreamtubeRadius(x1, simTime) * 0.97;
      float r2 = getStreamtubeRadius(x2, simTime) * 0.97;
      beginShape(QUAD_STRIP);
      for (int j = 0; j <= segs; j++) {
        float ang = map(j, 0, segs, 0, TWO_PI);
        vertex(x1, r1 * cos(ang), r1 * sin(ang));
        vertex(x2, r2 * cos(ang), r2 * sin(ang));
      }
      endShape();
    }

    float baseR = 54.0;
    float rCenter = getStreamtubeRadius(volumeSlugX, simTime);
    float areaRatio = sq(baseR / max(15.0, rCenter));
    float slugHalfLen = 14.0 * areaRatio;
    float xStart = constrain(volumeSlugX - slugHalfLen, xMin, xMax);
    float xEnd   = constrain(volumeSlugX + slugHalfLen, xMin, xMax);
    noStroke();
    fill(45, 225, 255, 105);
    for (int k = 0; k < 6; k++) {
      float sx1 = map(k, 0, 6, xStart, xEnd);
      float sx2 = map(k + 1, 0, 6, xStart, xEnd);
      float sr1 = getStreamtubeRadius(sx1, simTime) * 0.94;
      float sr2 = getStreamtubeRadius(sx2, simTime) * 0.94;
      beginShape(QUAD_STRIP);
      for (int j = 0; j <= segs; j++) {
        float ang = map(j, 0, segs, 0, TWO_PI);
        vertex(sx1, sr1 * cos(ang), sr1 * sin(ang));
        vertex(sx2, sr2 * cos(ang), sr2 * sin(ang));
      }
      endShape();
    }

    for (TubeParticle tp : tubeParticles) {
      float rLocal = getStreamtubeRadius(tp.x, simTime);
      float r = tp.radialRatio * (rLocal - 3.0);
      float speedNorm = constrain((baseR - rLocal) / 25.0, 0.0, 1.0);
      stroke(lerpColor(color(85, 200, 255, 210), color(255, 240, 120, 245), speedNorm));
      strokeWeight(5.0);
      point(tp.x, r * cos(tp.theta), r * sin(tp.theta));
    }
  }

  if (s2InternalLines) {
    noFill();
    stroke(255, 235, 60, 235);
    strokeWeight(2.8);
    beginShape();
    for (int i = 0; i <= rings; i++) {
      float x = map(i, 0, rings, xMin, xMax);
      float ty = turb * 7.0 * sin(0.08 * x - 6.0 * simTime);
      float tz = turb * 7.0 * cos(0.08 * x - 5.5 * simTime);
      vertex(x, ty, tz);
    }
    endShape();

    int innerLines = 8;
    for (int L = 0; L < innerLines; L++) {
      float baseAng = map(L, 0, innerLines, 0, TWO_PI);
      stroke(L % 2 == 0 ? color(255, 220, 55, 210) : color(95, 250, 165, 200));
      strokeWeight(2.0);
      beginShape();
      for (int i = 0; i <= rings; i++) {
        float x = map(i, 0, rings, xMin, xMax);
        float r = getStreamtubeRadius(x, simTime) * 0.56;
        float wave = turb * 0.25 * sin(0.07 * x - 5.5 * simTime + L);
        float ang = baseAng + wave;
        vertex(x, r * cos(ang), r * sin(ang));
      }
      endShape();
    }
  }

  if (s2TubeWall) {
    for (int i = 0; i < rings; i++) {
      float x1 = map(i, 0, rings, xMin, xMax);
      float x2 = map(i + 1, 0, rings, xMin, xMax);
      float r1 = getStreamtubeRadius(x1, simTime);
      float r2 = getStreamtubeRadius(x2, simTime);

      stroke(0, 215, 245, 115);
      strokeWeight(1.1);
      fill(0, 185, 230, 24);
      beginShape(QUAD_STRIP);
      for (int j = 0; j <= segs; j++) {
        float ang = map(j, 0, segs, 0, TWO_PI);
        vertex(x1, r1 * cos(ang), r1 * sin(ang));
        vertex(x2, r2 * cos(ang), r2 * sin(ang));
      }
      endShape();
    }
  }

  if (s2TangentVec) {
    float baseR = 54.0;
    for (float x = -180; x <= 180; x += 60) {
      float rLocal = getStreamtubeRadius(x, simTime);
      float areaRatio = sq(baseR / max(15.0, rLocal));
      float centerLen = constrain(24.0 * areaRatio, 18.0, 54.0);
      drawArrow3D(x, 0, 0, x + centerLen, 0, 0, color(255, 130, 45), 2.5);

      float ringR = rLocal * 0.56;
      float drdx = (getStreamtubeRadius(x + 4, simTime) - getStreamtubeRadius(x - 4, simTime)) / 8.0;
      float offLen = centerLen * lerp(0.65, 0.92, turb);
      for (int k = 0; k < 4; k++) {
        float ang = k * HALF_PI;
        float py = ringR * cos(ang);
        float pz = ringR * sin(ang);
        drawArrow3D(x, py, pz, x + offLen, py + offLen * drdx * cos(ang), pz + offLen * drdx * sin(ang), color(255, 215, 65), 1.9);
      }
    }
  }
}

// ============================================================================
// SCREEN 3/5: CYLINDER CROSS-FLOW, SEPARATION, WAKE & VORTEX TUBES
// ============================================================================
void renderScreen3_CylinderAndVortexTubes() {
  float turb = getTurbulenceIntensity();
  pushMatrix();
  translate(-65, 0, 0);

  fill(140, 155, 175);
  stroke(90, 105, 125);
  strokeWeight(1.0);
  drawCylinderZ(34, 150, 28);

  pushMatrix();
  translate(-35, 0, 0);
  fill(255, 60, 60);
  noStroke();
  sphere(6.5);
  popMatrix();

  if (s3Vectors) {
    for (float y = -75; y <= 75; y += 37.5) {
      drawArrow3D(-155, y, 0, -105, y, 0, color(0, 210, 255), 2.2);
    }
  }

  if (s3Separation) {
    noFill();
    stroke(255, 165, 50);
    strokeWeight(3.0);
    for (int side = -1; side <= 1; side += 2) {
      beginShape();
      for (float s = 0; s <= 290; s += 10) {
        float wave = (!isSteady || turb > 0.1) ? (10.0 + 12.0 * turb) * sin(0.042 * s - 4.2 * simTime) : 0;
        float sy = side * (34.0 + 22.0 * sqrt(s / 290.0)) + wave;
        vertex(s, sy, 0);
      }
      endShape();
    }
  }

  if (s3CylinderWake) {
    stroke(100, 200, 255, 180);
    strokeWeight(4.8);
    beginShape(POINTS);
    for (WakeParticle wkp : wakeParticles) {
      vertex(wkp.pos.x, wkp.pos.y, wkp.pos.z);
    }
    endShape();
  }

  if (s3VortexTubes) {
    for (int vIdx = 0; vIdx < 4; vIdx++) {
      float phase = (isSteady && turb < 0.1) ? vIdx * 70.0 : ((simTime * (65.0 + 35.0 * turb) + vIdx * 70.0) % 280.0);
      float vx = 52.0 + phase;
      float side = (vIdx % 2 == 0) ? -1.0 : 1.0;
      float vy = side * 26.0;

      pushMatrix();
      translate(vx, vy, 0);
      noFill();
      stroke(215, 95, 255, 215);
      strokeWeight(3.0);
      float spin = simTime * (3.5 + 3.0 * turb) * side;
      for (float z = -56; z <= 56; z += 28) {
        pushMatrix();
        translate(0, 0, z);
        rotateZ(spin);
        ellipse(0, 0, 30, 30);
        drawArrow3D(15, 0, 0, 15, side * 16, 0, color(240, 150, 255), 1.9);
        popMatrix();
      }
      stroke(255, 120, 255);
      strokeWeight(2.4);
      line(0, 0, -64, 0, 0, 64);
      popMatrix();
    }
  }
  popMatrix();
}

// ============================================================================
// SCREEN 4/5: TRUE TRANSPARENT 3D PIPE (PLASTIC, COPPER, METAL)
// LAYER-BY-LAYER SEGMENTED WATER FLOW FROM BEGINNING TO END,
// 3D REVOLVED PARABOLOID VELOCITY SURFACE ("3D Paraboloid"),
// LAYER-BY-LAYER SHEAR STRESS tau(r) & VISCOSITY GRADIENT mu_eff(r) / |du/dr|
// ============================================================================
void renderScreen4_PipeVelocityShearViscosity() {
  float turb = getTurbulenceIntensity();
  float pipeR = 66.0;
  float pipeHalfLen = 210.0;

  color pipeGlassTint, pipeRimCol;
  if (pipeMaterial == PIPE_PLASTIC) {
    pipeGlassTint = color(110, 225, 255, 24);
    pipeRimCol    = color(110, 235, 255, 235);
  } else if (pipeMaterial == PIPE_COPPER) {
    pipeGlassTint = color(235, 135, 75, 28);
    pipeRimCol    = color(245, 160, 100, 240);
  } else {
    pipeGlassTint = color(155, 170, 195, 30);
    pipeRimCol    = color(190, 205, 225, 240);
  }

  pushMatrix();
  translate(0, -18, 0);

  // STEP A: PIPE STRUCTURAL RIMS, ROUGHNESS TEETH & CENTERLINE
  stroke(pipeRimCol);
  strokeWeight(3.2);
  line(-pipeHalfLen, -pipeR, 0, pipeHalfLen, -pipeR, 0);
  line(-pipeHalfLen,  pipeR, 0, pipeHalfLen,  pipeR, 0);

  noFill();
  stroke(pipeRimCol);
  strokeWeight(2.4);
  pushMatrix();
  translate(-pipeHalfLen, 0, 0);
  rotateY(HALF_PI);
  ellipse(0, 0, pipeR * 2, pipeR * 2);
  popMatrix();
  pushMatrix();
  translate(pipeHalfLen, 0, 0);
  rotateY(HALF_PI);
  ellipse(0, 0, pipeR * 2, pipeR * 2);
  popMatrix();

  if (pipeMaterial == PIPE_METAL || pipeMaterial == PIPE_COPPER) {
    float toothH = (pipeMaterial == PIPE_METAL) ? 4.8 : 1.8;
    float stepX  = (pipeMaterial == PIPE_METAL) ? 14.0 : 22.0;
    stroke(pipeRimCol);
    strokeWeight(pipeMaterial == PIPE_METAL ? 2.0 : 1.2);
    for (float rx = -pipeHalfLen + 8; rx <= pipeHalfLen - 8; rx += stepX) {
      line(rx, -pipeR, 0, rx + stepX * 0.5, -pipeR + toothH, 0);
      line(rx + stepX * 0.5, -pipeR + toothH, 0, rx + stepX, -pipeR, 0);
      line(rx, pipeR, 0, rx + stepX * 0.5, pipeR - toothH, 0);
      line(rx + stepX * 0.5, pipeR - toothH, 0, rx + stepX, pipeR, 0);
    }
  }

  stroke(255, 255, 255, 95);
  strokeWeight(1.2);
  for (float cx = -pipeHalfLen; cx < pipeHalfLen; cx += 16) {
    line(cx, 0, 0, cx + 8, 0, 0);
  }

  // STEP B: FLUID FLOWING LAYER BY LAYER AS AXIAL SEGMENTS (BEGINNING TO END)
  if (s4PipeProfile) {
    int numLayers = 11;
    float bandHalfH = (pipeR * 1.88) / (numLayers * 2.0);
    float roughGain = (pipeMaterial == PIPE_PLASTIC) ? 0.85 : ((pipeMaterial == PIPE_COPPER) ? 1.0 : 1.30);

    float segPitch = 44.0;
    float segLen   = 35.0;

    for (int L = 0; L < numLayers; L++) {
      float rNorm = map(L, 0, numLayers - 1, -0.92, 0.92);
      float baseY = rNorm * pipeR;
      float uLayerRatio = getPipeVelocityRatio(rNorm, L * 0.55);

      stroke(65, 185, 250, 55);
      strokeWeight(1.0);
      line(-pipeHalfLen, baseY - bandHalfH, -1, pipeHalfLen, baseY - bandHalfH, -1);
      line(-pipeHalfLen, baseY + bandHalfH, -1, pipeHalfLen, baseY + bandHalfH, -1);

      float layerTravel = (pipeLayerPhase * max(0.05, uLayerRatio)) % segPitch;

      color segFillCol = lerpColor(color(35, 165, 245, 78), color(85, 245, 225, 115), constrain(uLayerRatio, 0, 1));
      color segEdgeCol = lerpColor(color(95, 215, 255, 185), color(255, 240, 120, 235), constrain(uLayerRatio, 0, 1));

      for (float rawStart = -pipeHalfLen - segPitch + layerTravel; rawStart < pipeHalfLen; rawStart += segPitch) {
        float x0 = max(-pipeHalfLen, rawStart);
        float x1 = min(pipeHalfLen, rawStart + segLen);
        if (x1 - x0 < 2.0) continue;

        float eddyY0 = 0.0;
        float eddyY1 = 0.0;
        float eddyZ0 = 0.0;
        float eddyZ1 = 0.0;
        if (turb > 0.01) {
          float wallDamp = sin(PI * (1.0 - abs(rNorm)));
          float amp = 5.0 * turb * roughGain * wallDamp;
          eddyY0 = amp * sin(0.055 * x0 - 7.5 * simTime + L * 1.3);
          eddyY1 = amp * sin(0.055 * x1 - 7.5 * simTime + L * 1.3);
          eddyZ0 = amp * 0.65 * cos(0.048 * x0 - 6.8 * simTime + L * 1.9);
          eddyZ1 = amp * 0.65 * cos(0.048 * x1 - 6.8 * simTime + L * 1.9);
        }

        noStroke();
        fill(segFillCol);
        beginShape(QUADS);
        vertex(x0, baseY + eddyY0 - bandHalfH * 0.86, eddyZ0);
        vertex(x1, baseY + eddyY1 - bandHalfH * 0.86, eddyZ1);
        vertex(x1, baseY + eddyY1 + bandHalfH * 0.86, eddyZ1);
        vertex(x0, baseY + eddyY0 + bandHalfH * 0.86, eddyZ0);
        endShape();

        stroke(segEdgeCol);
        strokeWeight(1.3);
        line(x0, baseY + eddyY0 - bandHalfH * 0.86, eddyZ0 + 0.5, x1, baseY + eddyY1 - bandHalfH * 0.86, eddyZ1 + 0.5);
        line(x0, baseY + eddyY0 + bandHalfH * 0.86, eddyZ0 + 0.5, x1, baseY + eddyY1 + bandHalfH * 0.86, eddyZ1 + 0.5);
        strokeWeight(2.2);
        line(x1, baseY + eddyY1 - bandHalfH * 0.86, eddyZ1 + 0.8, x1, baseY + eddyY1 + bandHalfH * 0.86, eddyZ1 + 0.8);
      }
    }

    for (PipeParticle pp : pipeParticles) {
      float uRatio = getPipeVelocityRatio(pp.rNorm, pp.phase);
      float py = pp.rNorm * (pipeR - 3.0);
      float maxZ = sqrt(max(0.0, sq(pipeR - 3.0) - py * py));
      float pz = pp.zNorm * maxZ;
      stroke(lerpColor(color(65, 165, 255, 185), color(255, 235, 95, 245), uRatio));
      strokeWeight(4.2);
      point(pp.x, py, pz);
    }

    float[] stations = {-165.0, -45.0};
    float maxVecLen = 76.0;

    if (s4Paraboloid3D) {
      for (int s = 0; s < stations.length; s++) {
        float sx = stations[s];
        float stPhase = s * 2.1;

        noFill();
        stroke(255, 255, 255, 140);
        strokeWeight(1.5);
        pushMatrix();
        translate(sx, 0, 0);
        rotateY(HALF_PI);
        ellipse(0, 0, pipeR * 2, pipeR * 2);
        popMatrix();

        if (turb > 0.05 || !isSteady) {
          noFill();
          stroke(255, 255, 255, 70);
          strokeWeight(1.0);
          int refRings = 4;
          int refSegs = 20;
          for (int rr = 1; rr < refRings; rr++) {
            float rFrac = float(rr) / refRings;
            float rad = rFrac * pipeR;
            float uRef = maxVecLen * getPipeLaminarParabolicRatio(rFrac);
            beginShape();
            for (int j = 0; j <= refSegs; j++) {
              float th = map(j, 0, refSegs, 0, TWO_PI);
              vertex(sx + uRef, rad * cos(th), rad * sin(th));
            }
            endShape();
          }
        }

        int rSteps = 12;
        int thSteps = 28;
        for (int ri = 0; ri < rSteps; ri++) {
          float r1 = float(ri) / rSteps;
          float r2 = float(ri + 1) / rSteps;
          float rad1 = r1 * pipeR;
          float rad2 = r2 * pipeR;

          beginShape(QUAD_STRIP);
          for (int ti = 0; ti <= thSteps; ti++) {
            float th = map(ti, 0, thSteps, 0, TWO_PI);
            float u1 = getPipeVelocityRatio3D(r1, th, stPhase);
            float u2 = getPipeVelocityRatio3D(r2, th, stPhase);

            color c1 = lerpColor(color(0, 175, 255, 70), color(255, 225, 65, 145), constrain(u1, 0, 1));
            color c2 = lerpColor(color(0, 175, 255, 70), color(255, 225, 65, 145), constrain(u2, 0, 1));

            stroke(255, 245, 175, (ri % 3 == 0) ? 95 : 28);
            strokeWeight(0.9);
            fill(c1);
            vertex(sx + maxVecLen * u1, rad1 * cos(th), rad1 * sin(th));
            fill(c2);
            vertex(sx + maxVecLen * u2, rad2 * cos(th), rad2 * sin(th));
          }
          endShape();
        }

        for (int m = 0; m < 8; m++) {
          float th = m * (TWO_PI / 8.0);
          noFill();
          stroke(m % 2 == 0 ? color(0, 240, 255, 225) : color(255, 225, 75, 200));
          strokeWeight(m % 2 == 0 ? 2.2 : 1.4);
          beginShape();
          for (int ri = 0; ri <= 18; ri++) {
            float rFrac = float(ri) / 18.0;
            float rad = rFrac * pipeR;
            float uVal = getPipeVelocityRatio3D(rFrac, th, stPhase);
            vertex(sx + maxVecLen * uVal, rad * cos(th), rad * sin(th));
          }
          endShape();
        }

        for (int m = 0; m < 6; m++) {
          float th = m * (TWO_PI / 6.0);
          for (int ri = 1; ri <= 3; ri++) {
            float rFrac = ri * 0.28;
            float rad = rFrac * pipeR;
            float uVal = getPipeVelocityRatio3D(rFrac, th, stPhase);
            float vx = maxVecLen * uVal;
            if (vx > 3.0) {
              float py = rad * cos(th);
              float pz = rad * sin(th);
              color vCol = lerpColor(color(0, 210, 255), color(255, 230, 70), constrain(uVal, 0, 1));
              drawArrow3D(sx, py, pz, sx + vx, py, pz, vCol, 1.8);
            }
          }
        }
      }
    } else {
      for (int s = 0; s < stations.length; s++) {
        float sx = stations[s];
        float stPhase = s * 2.1;

        stroke(255, 255, 255, 185);
        strokeWeight(1.8);
        line(sx, -pipeR, 3, sx, pipeR, 3);

        if (turb > 0.05 || !isSteady) {
          stroke(255, 255, 255, 95);
          strokeWeight(1.4);
          for (int i = 0; i < 24; i += 2) {
            float r1 = map(i, 0, 24, -1.0, 1.0);
            float r2 = map(i + 1, 0, 24, -1.0, 1.0);
            float vx1 = maxVecLen * getPipeLaminarParabolicRatio(r1);
            float vx2 = maxVecLen * getPipeLaminarParabolicRatio(r2);
            line(sx + vx1, r1 * pipeR, 3, sx + vx2, r2 * pipeR, 3);
          }
        }

        noFill();
        stroke(0, 240, 255);
        strokeWeight(3.4);
        beginShape();
        int profSamples = 56;
        for (int i = 0; i <= profSamples; i++) {
          float rNorm = map(i, 0, profSamples, -1.0, 1.0);
          float py = rNorm * pipeR;
          float vx = maxVecLen * getPipeVelocityRatio(rNorm, stPhase);
          vertex(sx + vx, py, 4);
        }
        endShape();

        for (int i = 1; i <= 11; i++) {
          float rNorm = map(i, 0, 12, -1.0, 1.0);
          float py = rNorm * pipeR;
          float uVal = getPipeVelocityRatio(rNorm, stPhase);
          float vx = maxVecLen * uVal;
          if (vx > 2.5) {
            color vCol = lerpColor(color(0, 200, 255), color(255, 225, 65), constrain(uVal, 0, 1));
            drawArrow3D(sx, py, 4, sx + vx, py, 4, vCol, 2.0);
          }
        }

        fill(255, 80, 80);
        noStroke();
        pushMatrix();
        translate(sx, -pipeR, 4);
        sphere(3.8);
        popMatrix();
        pushMatrix();
        translate(sx, pipeR, 4);
        sphere(3.8);
        popMatrix();
      }
    }

    float probeRNorm = constrain(seedY / 95.0, -1.0, 1.0);
    float probeY = probeRNorm * pipeR;
    float probeVx = maxVecLen * getPipeVelocityRatio(probeRNorm, 2.1);
    drawArrow3D(-45, probeY, 7, -45 + probeVx, probeY, 7, color(255, 255, 255), 3.0);
    pushMatrix();
    translate(-45 + probeVx, probeY, 7);
    fill(255, 235, 75);
    noStroke();
    sphere(5.2);
    popMatrix();
  }

  // STEP C: LAYER-BY-LAYER SHEAR STRESS tau(r) ACROSS PIPE (Station x = +68)
  if (s4ShearStress) {
    pushMatrix();
    translate(68, 0, 0);

    stroke(255, 255, 255, 185);
    strokeWeight(1.8);
    line(0, -pipeR, 4, 0, pipeR, 4);

    float shearScale = 44.0;
    int shearLayers = 11;
    float bandH = (pipeR * 1.92) / shearLayers;

    for (int i = 0; i < shearLayers; i++) {
      float rNorm = map(i, 0, shearLayers - 1, -0.95, 0.95);
      float py = rNorm * pipeR;
      float sNorm = getNormalizedShearStress(rNorm);
      float tx = shearScale * sNorm;
      float magRatio = constrain(abs(sNorm) / 1.25, 0.0, 1.0);

      noStroke();
      fill(lerpColor(color(85, 235, 155, 45), color(255, 70, 90, 95), magRatio));
      beginShape(QUADS);
      vertex(0,  py - bandH * 0.42, 3);
      vertex(tx, py - bandH * 0.42, 3);
      vertex(tx, py + bandH * 0.42, 3);
      vertex(0,  py + bandH * 0.42, 3);
      endShape();

      if (abs(rNorm) >= 0.08) {
        color arrowCol = lerpColor(color(255, 175, 85), color(255, 75, 95), magRatio);
        drawArrow3D(0, py, 5, tx, py, 5, arrowCol, 2.0);
      }
    }

    noFill();
    stroke(255, 80, 95);
    strokeWeight(3.2);
    beginShape();
    for (int i = 0; i <= 32; i++) {
      float rNorm = map(i, 0, 32, -1.0, 1.0);
      float py = rNorm * pipeR;
      float tx = shearScale * getNormalizedShearStress(rNorm);
      vertex(tx, py, 5);
    }
    endShape();

    fill(95, 245, 155);
    noStroke();
    sphere(4.6);

    float wallDragLen = 28.0 * abs(getNormalizedShearStress(1.0));
    drawArrow3D(-18, -pipeR - 7, 5, -18 + wallDragLen, -pipeR - 7, 5, color(255, 75, 90), 2.4);
    drawArrow3D(-18,  pipeR + 7, 5, -18 + wallDragLen,  pipeR + 7, 5, color(255, 75, 90), 2.4);

    popMatrix();
  }

  // STEP D: LAYER-BY-LAYER VISCOSITY GRADIENT mu_eff(r) & |du/dr| (Station x = +162)
  if (s4ViscGrad) {
    pushMatrix();
    translate(162, 0, 0);

    stroke(255, 255, 255, 185);
    strokeWeight(1.8);
    line(0, -pipeR, 4, 0, pipeR, 4);

    float gradScale = 36.0;
    float viscScale = 40.0;
    int vLayers = 11;
    float bandH = (pipeR * 1.92) / vLayers;

    for (int i = 0; i < vLayers; i++) {
      float rNorm = map(i, 0, vLayers - 1, -0.95, 0.95);
      float py = rNorm * pipeR;
      float mx = viscScale * getNormalizedEffectiveViscosity(rNorm);
      float gx = gradScale * getNormalizedVelocityGradient(rNorm);

      noStroke();
      fill(215, 95, 255, 78);
      beginShape(QUADS);
      vertex(0,   py - bandH * 0.40, 3);
      vertex(-mx, py - bandH * 0.40, 3);
      vertex(-mx, py + bandH * 0.40, 3);
      vertex(0,   py + bandH * 0.40, 3);
      endShape();
      stroke(230, 130, 255, 210);
      strokeWeight(1.6);
      line(0, py, 5, -mx, py, 5);

      noStroke();
      fill(255, 195, 45, 78);
      beginShape(QUADS);
      vertex(0,  py - bandH * 0.40, 3);
      vertex(gx, py - bandH * 0.40, 3);
      vertex(gx, py + bandH * 0.40, 3);
      vertex(0,  py + bandH * 0.40, 3);
      endShape();
      stroke(255, 210, 75, 215);
      strokeWeight(1.6);
      line(0, py, 5, gx, py, 5);
    }

    noFill();
    stroke(255, 195, 45);
    strokeWeight(3.2);
    beginShape();
    for (int i = 0; i <= 44; i++) {
      float rNorm = map(i, 0, 44, -1.0, 1.0);
      float py = rNorm * pipeR;
      float gx = gradScale * getNormalizedVelocityGradient(rNorm);
      vertex(gx, py, 5);
    }
    endShape();

    noFill();
    stroke(215, 95, 255);
    strokeWeight(3.2);
    beginShape();
    for (int i = 0; i <= 44; i++) {
      float rNorm = map(i, 0, 44, -1.0, 1.0);
      float py = rNorm * pipeR;
      float mx = viscScale * getNormalizedEffectiveViscosity(rNorm);
      vertex(-mx, py, 5);
    }
    endShape();

    popMatrix();
  }

  // STEP E: HYDRAULIC GRADE LINE (HGL) & ENERGY GRADE LINE (EGL) ABOVE PIPE
  if (s4HGLEGL) {
    float f = getDarcyFrictionFactor(reynoldsNumber);
    float slopeDrop = constrain(12.0 + (f / 0.032) * (10.0 + 26.0 * turb), 10.0, 44.0);
    float velHead = 10.0 + 18.0 * turb;

    noFill();
    stroke(255, 75, 95);
    strokeWeight(2.8);
    beginShape();
    for (float x = -pipeHalfLen; x <= pipeHalfLen; x += 14) {
      float drop = map(x, -pipeHalfLen, pipeHalfLen, 0, slopeDrop);
      vertex(x, -pipeR - 38 + drop, 0);
    }
    endShape();

    stroke(0, 225, 255);
    strokeWeight(2.8);
    beginShape();
    for (float x = -pipeHalfLen; x <= pipeHalfLen; x += 14) {
      float drop = map(x, -pipeHalfLen, pipeHalfLen, 0, slopeDrop);
      vertex(x, -pipeR - 38 + drop + velHead, 0);
    }
    endShape();

    for (float x = -175; x <= 175; x += 70) {
      float drop = map(x, -pipeHalfLen, pipeHalfLen, 0, slopeDrop);
      float eglY = -pipeR - 38 + drop;
      float hglY = eglY + velHead;
      stroke(0, 225, 255, 150);
      strokeWeight(1.6);
      line(x, -pipeR, 0, x, hglY, 0);
      stroke(255, 215, 60, 190);
      strokeWeight(1.8);
      line(x, hglY, 0, x, eglY, 0);
    }
  }

  // STEP F: FULL 360-DEGREE TRANSPARENT GLASS PIPE WALL
  hint(DISABLE_DEPTH_MASK);
  int segs = 32;
  noStroke();
  fill(pipeGlassTint);
  beginShape(QUAD_STRIP);
  for (int j = 0; j <= segs; j++) {
    float a = map(j, 0, segs, 0, TWO_PI);
    float py = pipeR * cos(a);
    float pz = pipeR * sin(a);
    vertex(-pipeHalfLen, py, pz);
    vertex( pipeHalfLen, py, pz);
  }
  endShape();
  hint(ENABLE_DEPTH_MASK);

  popMatrix();

  // STEP G: OPTIONAL FLOW NET & FLAT-PLATE BOUNDARY LAYER OVERLAY
  if (s4FlowNetBL) {
    pushMatrix();
    translate(-110, 95, 0);
    stroke(0, 215, 240, 175);
    strokeWeight(1.8);
    noFill();
    for (int i = 1; i <= 4; i++) {
      float c = i * 14.0;
      beginShape();
      for (float t = 0.25; t <= 2.0; t += 0.1) {
        vertex(-75 + t * 75, -c / (0.35 + t * 0.55), 0);
      }
      endShape();
    }
    popMatrix();

    pushMatrix();
    translate(105, 95, 0);
    fill(130, 140, 160);
    noStroke();
    box(160, 6, 60);
    float blScale = lerp(4.2, 6.8, turb);
    noFill();
    stroke(255, 210, 60);
    strokeWeight(2.2);
    beginShape();
    for (float x = -75; x <= 75; x += 10) {
      float delta = blScale * sqrt(max(1.0, x + 75));
      vertex(x, -3 - delta, 0);
    }
    endShape();
    popMatrix();
  }
}

// ============================================================================
// SCREEN 5/5 (LAST SCREEN):
// - LEFT DOMAIN: FLOWING WATER CHANNEL WITH WHIRLPOOL & SUBMERGED VORTEX
// - RIGHT DOMAIN: URBAN LAND WITH TORNADO IN BETWEEN 3D BUILDINGS
// - CROSS-SECTIONS: RANKINE VELOCITY CONTOUR BANDS + TANGENTIAL CONTOUR VECTORS
// ============================================================================
float getScreen5CoreScale() {
  return map(seedZ, -95.0, 95.0, 0.55, 1.55);
}

// Rankine vortex tangential speed ratio V_theta(r) / V_max in [0, 1]
float getRankineSpeedRatio(float r, float rCore) {
  float rc = max(4.0, rCore);
  if (r <= rc) {
    return constrain(r / rc, 0.0, 1.0);
  } else {
    return constrain(rc / r, 0.0, 1.0);
  }
}

// Scientific contour color palette: Blue (low) -> Cyan -> Green -> Yellow -> Red (peak core wall)
color getContourVelocityColor(float normSpeed, int alphaVal) {
  float s = constrain(normSpeed, 0.0, 1.0);
  if (s < 0.35) {
    return lerpColor(color(20, 95, 235, alphaVal), color(0, 225, 255, alphaVal), s / 0.35);
  } else if (s < 0.70) {
    return lerpColor(color(0, 225, 255, alphaVal), color(110, 245, 95, alphaVal), (s - 0.35) / 0.35);
  } else {
    return lerpColor(color(255, 225, 50, alphaVal), color(255, 55, 70, alphaVal), (s - 0.70) / 0.30);
  }
}

void renderScreen5_WhirlpoolVortexTornado() {
  float turb = getTurbulenceIntensity();
  float coreScale = getScreen5CoreScale();
  float swirlGain = (0.75 + 1.25 * turb) * (isSteady ? 1.0 : (1.0 + 0.30 * sin(2.5 * simTime)));

  // Domain coordinates
  float waterSurfY = 22.0;
  float riverBedY  = 86.0;
  float groundY    = 22.0;

  // Whirlpool center in flowing water (left-back)
  float wpX = -152.0;
  float wpZ = -42.0;
  float wpCoreR = 11.0 * coreScale;
  float wpMaxR  = 54.0;

  // Submerged Water Vortex center in flowing water (left-front)
  float wvX = -78.0 + (isSteady ? 0.0 : 8.0 * sin(2.1 * simTime));
  float wvZ = 44.0;
  float wvCoreR = 10.5 * coreScale;
  float wvMaxR  = 48.0;

  // Tornado center on land in between 3D buildings (right domain)
  float swayX = (isSteady && turb < 0.05) ? 0.0 : (6.5 + 9.0 * turb) * sin(2.4 * simTime);
  float swayZ = (isSteady && turb < 0.05) ? 0.0 : (5.5 + 8.0 * turb) * cos(2.0 * simTime);
  float torX = 106.0 + swayX;
  float torZ = 2.0 + swayZ;

  // Interactive cross-section cut height controlled by Slider 1 ("Section Cut Height")
  // seedY = -95 -> y = +70 (deep underwater slice), seedY = +95 -> y = -105 (upper building slice)
  float interactiveCutY = map(seedY, -95.0, 95.0, 72.0, -108.0);
  float waterCutY   = constrain(interactiveCutY, waterSurfY + 12.0, riverBedY - 8.0);
  float tornadoCutY = constrain(interactiveCutY, -108.0, groundY - 8.0);

  // --------------------------------------------------------------------------
  // 1. RIVER CHANNEL BED, EMBANKMENT WALL & URBAN LAND BASE
  // --------------------------------------------------------------------------
  // Riverbed & channel walls (x from -225 to -18, z from -118 to +118)
  fill(24, 58, 86);
  stroke(55, 135, 185, 140);
  strokeWeight(1.2);
  beginShape(QUADS);
  vertex(-225, riverBedY, -118);
  vertex(-18,  riverBedY, -118);
  vertex(-18,  riverBedY,  118);
  vertex(-225, riverBedY,  118);
  endShape();

  // Left outer river wall & center riverbank divider between water and land
  fill(46, 62, 82);
  stroke(95, 120, 145, 160);
  beginShape(QUADS);
  vertex(-225, waterSurfY - 4, -118);
  vertex(-225, riverBedY,      -118);
  vertex(-225, riverBedY,       118);
  vertex(-225, waterSurfY - 4,  118);
  endShape();

  // Concrete embankment separating flowing water and urban land
  pushMatrix();
  translate(-14, (waterSurfY - 4 + riverBedY) * 0.5, 0);
  fill(78, 90, 108);
  stroke(135, 150, 175);
  strokeWeight(1.2);
  box(10, riverBedY - waterSurfY + 6, 236);
  popMatrix();

  // Urban Land Ground Slab (x from -10 to +228, z from -118 to +118)
  fill(44, 52, 64);
  stroke(95, 110, 130, 150);
  strokeWeight(1.2);
  beginShape(QUADS);
  vertex(-10, groundY, -118);
  vertex(228, groundY, -118);
  vertex(228, groundY,  118);
  vertex(-10, groundY,  118);
  endShape();

  // Street canyon road markings between the buildings
  stroke(220, 225, 235, 120);
  strokeWeight(1.6);
  for (float rz = -105; rz <= 105; rz += 22) {
    line(106, groundY - 0.5, rz, 106, groundY - 0.5, rz + 11);
  }
  for (float rx = 2; rx <= 215; rx += 22) {
    line(rx, groundY - 0.5, 0, rx + 11, groundY - 0.5, 0);
  }

  // Flowing water direction arrows along the channel (+z flow)
  for (float fx = -195; fx <= -45; fx += 50) {
    float flowShift = (simTime * 55.0) % 44.0;
    for (float fz = -105 + flowShift; fz <= 95; fz += 44) {
      if (dist(fx, fz, wpX, wpZ) > wpMaxR * 0.85 && dist(fx, fz, wvX, wvZ) > wvMaxR * 0.85) {
        drawArrow3D(fx, waterSurfY - 1.5, fz, fx, waterSurfY - 1.5, fz + 20, color(75, 215, 255, 195), 1.8);
      }
    }
  }

  // --------------------------------------------------------------------------
  // 2. URBAN 3D BUILDINGS SURROUNDING THE TORNADO STREET CANYON
  // --------------------------------------------------------------------------
  if (s5Buildings) {
    drawUrbanBuilding(34,  groundY, -64, 56, 132, 56, color(68, 86, 114));
    drawUrbanBuilding(178, groundY, -60, 62, 162, 60, color(62, 80, 108));
    drawUrbanBuilding(36,  groundY,  66, 58, 148, 58, color(72, 90, 118));
    drawUrbanBuilding(180, groundY,  64, 60, 124, 58, color(66, 84, 112));
  }

  // --------------------------------------------------------------------------
  // 3. FLOWING WATER WHIRLPOOL (FREE-SURFACE DEPRESSION FUNNEL)
  // --------------------------------------------------------------------------
  if (s5Whirlpool) {
    int rRings = 16;
    int segs = 32;
    float funnelDepth = constrain(42.0 * (0.7 + 0.45 * turb) / max(0.7, coreScale * 0.85), 24.0, 56.0);

    for (int ri = 0; ri < rRings; ri++) {
      float r1 = map(ri, 0, rRings, 3.5, wpMaxR);
      float r2 = map(ri + 1, 0, rRings, 3.5, wpMaxR);

      float y1 = waterSurfY + funnelDepth * exp(-sq(r1 / (wpCoreR * 1.45)));
      float y2 = waterSurfY + funnelDepth * exp(-sq(r2 / (wpCoreR * 1.45)));

      float v1 = getRankineSpeedRatio(r1, wpCoreR);
      color ringCol = lerpColor(color(20, 145, 235, 115), color(155, 248, 255, 215), v1);

      stroke(170, 242, 255, (ri % 3 == 0) ? 185 : 55);
      strokeWeight(ri % 3 == 0 ? 1.4 : 0.7);
      fill(ringCol);

      beginShape(QUAD_STRIP);
      for (int j = 0; j <= segs; j++) {
        float th = map(j, 0, segs, 0, TWO_PI);
        float ripple1 = 1.6 * sin(4.0 * th + 6.5 * simTime - r1 * 0.25);
        float ripple2 = 1.6 * sin(4.0 * th + 6.5 * simTime - r2 * 0.25);
        vertex(wpX + r1 * cos(th), y1 + ripple1, wpZ + r1 * sin(th));
        vertex(wpX + r2 * cos(th), y2 + ripple2, wpZ + r2 * sin(th));
      }
      endShape();
    }

    // Spiraling inward streamlines on the Whirlpool funnel surface
    for (int arm = 0; arm < 4; arm++) {
      noFill();
      stroke(235, 252, 255, 225);
      strokeWeight(2.0);
      beginShape();
      for (int k = 0; k <= 26; k++) {
        float frac = float(k) / 26.0;
        float r = lerp(wpMaxR * 0.92, 4.0, frac);
        float ang = arm * HALF_PI + frac * TWO_PI * 1.85 + simTime * 3.8 * swirlGain;
        float sy = waterSurfY + funnelDepth * exp(-sq(r / (wpCoreR * 1.45))) - 0.8;
        vertex(wpX + r * cos(ang), sy, wpZ + r * sin(ang));
      }
      endShape();
    }
  }

  // --------------------------------------------------------------------------
  // 4. SUBMERGED & SURFACE WATER VORTEX IN FLOWING STREAM
  // --------------------------------------------------------------------------
  if (s5WaterVortex) {
    // Vortex core axis column (tilts slightly downstream with the current)
    float topX = wvX;
    float topZ = wvZ;
    float botX = wvX;
    float botZ = wvZ - 10.0;

    stroke(95, 210, 255, 220);
    strokeWeight(2.6);
    line(topX, waterSurfY, topZ, botX, riverBedY, botZ);

    // Helical vortex tubes / streamlines wrapping around the water vortex core
    for (int h = 0; h < 3; h++) {
      noFill();
      stroke(h == 0 ? color(0, 240, 255, 235) : color(115, 245, 175, 210));
      strokeWeight(2.2);
      beginShape();
      for (int step = 0; step <= 32; step++) {
        float frac = float(step) / 32.0;
        float vy = lerp(waterSurfY + 2, riverBedY - 2, frac);
        float cx = lerp(topX, botX, frac);
        float cz = lerp(topZ, botZ, frac);
        float rad = wvCoreR * (1.25 - 0.35 * frac);
        float ang = h * (TWO_PI / 3.0) + frac * TWO_PI * 3.0 - simTime * 4.5 * swirlGain;
        vertex(cx + rad * cos(ang), vy, cz + rad * sin(ang));
      }
      endShape();
    }

    // Translucent low-pressure vortex core cylinder
    noStroke();
    fill(45, 185, 255, 65);
    int vSegs = 24;
    beginShape(QUAD_STRIP);
    for (int j = 0; j <= vSegs; j++) {
      float th = map(j, 0, vSegs, 0, TWO_PI);
      vertex(topX + wvCoreR * cos(th), waterSurfY + 1, topZ + wvCoreR * sin(th));
      vertex(botX + wvCoreR * 0.75 * cos(th), riverBedY - 1, botZ + wvCoreR * 0.75 * sin(th));
    }
    endShape();
  }

  // Flowing water tracer particles (advecting downstream & swirling in Whirlpool + Vortex)
  for (ChannelWaterParticle cwp : channelParticles) {
    float speedCol = constrain(cwp.localSpeed / 120.0, 0.0, 1.0);
    stroke(lerpColor(color(65, 185, 255, 185), color(255, 245, 125, 245), speedCol));
    strokeWeight(4.2);
    point(cwp.pos.x, cwp.pos.y, cwp.pos.z);
  }

  // --------------------------------------------------------------------------
  // 5. LAND TORNADO IN BETWEEN 3D BUILDINGS
  // --------------------------------------------------------------------------
  float torBaseCoreR = 11.0 * coreScale;
  float torTopY = -132.0;

  if (s5Tornado) {
    // Overhead dark storm cloud deck feeding the tornado
    pushMatrix();
    translate(106, torTopY - 8, 0);
    fill(38, 44, 58, 215);
    stroke(85, 95, 120, 130);
    strokeWeight(1.2);
    box(225, 14, 225);
    popMatrix();

    // Multi-layered funnel cloud from ground (groundY) up to storm cloud (torTopY)
    int yLevels = 20;
    int tSegs = 30;
    for (int shell = 0; shell < 2; shell++) {
      float shellMult = (shell == 0) ? 1.0 : 1.55;
      int alphaShell = (shell == 0) ? 115 : 48;

      for (int yi = 0; yi < yLevels; yi++) {
        float f1 = float(yi) / yLevels;
        float f2 = float(yi + 1) / yLevels;
        float y1 = lerp(groundY, torTopY, f1);
        float y2 = lerp(groundY, torTopY, f2);

        float cx1 = lerp(torX, 106.0, f1 * 0.65) + 4.0 * sin(f1 * PI + 3.0 * simTime);
        float cz1 = lerp(torZ, 0.0,   f1 * 0.65) + 4.0 * cos(f1 * PI + 2.6 * simTime);
        float cx2 = lerp(torX, 106.0, f2 * 0.65) + 4.0 * sin(f2 * PI + 3.0 * simTime);
        float cz2 = lerp(torZ, 0.0,   f2 * 0.65) + 4.0 * cos(f2 * PI + 2.6 * simTime);

        float r1 = (torBaseCoreR + 34.0 * pow(f1, 1.55)) * shellMult;
        float r2 = (torBaseCoreR + 34.0 * pow(f2, 1.55)) * shellMult;

        stroke(shell == 0 ? color(220, 185, 255, 85) : color(160, 195, 235, 35));
        strokeWeight(0.8);
        fill(shell == 0 ? color(175, 155, 210, alphaShell) : color(130, 155, 195, alphaShell));

        beginShape(QUAD_STRIP);
        for (int j = 0; j <= tSegs; j++) {
          float th = map(j, 0, tSegs, 0, TWO_PI);
          float twist1 = th - simTime * 5.2 * swirlGain + f1 * 4.5;
          float twist2 = th - simTime * 5.2 * swirlGain + f2 * 4.5;
          float wob1 = (1.5 + 3.5 * turb) * sin(3.0 * twist1);
          float wob2 = (1.5 + 3.5 * turb) * sin(3.0 * twist2);
          vertex(cx1 + (r1 + wob1) * cos(th), y1, cz1 + (r1 + wob1) * sin(th));
          vertex(cx2 + (r2 + wob2) * cos(th), y2, cz2 + (r2 + wob2) * sin(th));
        }
        endShape();
      }
    }

    // Helical suction wind ribbons spiraling up the tornado funnel
    for (int rib = 0; rib < 4; rib++) {
      noFill();
      stroke(rib % 2 == 0 ? color(245, 145, 255, 230) : color(110, 235, 255, 215));
      strokeWeight(2.2);
      beginShape();
      for (int yi = 0; yi <= 28; yi++) {
        float frac = float(yi) / 28.0;
        float vy = lerp(groundY, torTopY + 4, frac);
        float cx = lerp(torX, 106.0, frac * 0.65) + 4.0 * sin(frac * PI + 3.0 * simTime);
        float cz = lerp(torZ, 0.0,   frac * 0.65) + 4.0 * cos(frac * PI + 2.6 * simTime);
        float rad = (torBaseCoreR + 34.0 * pow(frac, 1.55)) * 1.15;
        float ang = rib * HALF_PI + frac * TWO_PI * 2.6 - simTime * 6.0 * swirlGain;
        vertex(cx + rad * cos(ang), vy, cz + rad * sin(ang));
      }
      endShape();
    }

    // Swirling debris & dust particles between the buildings
    for (TornadoDebrisParticle tdp : tornadoDebris) {
      float frac = constrain((groundY - tdp.y) / (groundY - torTopY), 0.0, 1.0);
      float cx = lerp(torX, 106.0, frac * 0.65);
      float cz = lerp(torZ, 0.0,   frac * 0.65);
      float px = cx + tdp.r * cos(tdp.theta);
      float pz = cz + tdp.r * sin(tdp.theta);
      stroke(frac < 0.25 ? color(235, 185, 115, 230) : color(235, 165, 255, 220));
      strokeWeight(4.5);
      point(px, tdp.y, pz);
    }
  }

  // --------------------------------------------------------------------------
  // 6. CROSS-SECTION VELOCITY CONTOURS & TANGENTIAL CONTOUR VELOCITY VECTORS
  //    Rendered at the cross-section slices of Whirlpool, Water Vortex & Tornado!
  // --------------------------------------------------------------------------
  if (s5Contours) {
    // A. Cross-Section at Whirlpool in flowing water
    if (s5Whirlpool) {
      renderVortexCrossSectionContours(wpX, waterCutY, wpZ, wpCoreR, wpMaxR, -1.0, swirlGain, "WHIRLPOOL");
    }

    // B. Cross-Section at Water Vortex in flowing water
    if (s5WaterVortex) {
      float fracW = constrain((waterCutY - waterSurfY) / (riverBedY - waterSurfY), 0.0, 1.0);
      float sliceWvZ = lerp(wvZ, wvZ - 10.0, fracW);
      renderVortexCrossSectionContours(wvX, waterCutY, sliceWvZ, wvCoreR, wvMaxR, 1.0, swirlGain, "VORTEX");
    }

    // C. Cross-Section at Tornado in between the 3D buildings
    if (s5Tornado) {
      float fracT = constrain((groundY - tornadoCutY) / (groundY - torTopY), 0.0, 1.0);
      float sliceTorX = lerp(torX, 106.0, fracT * 0.65) + 4.0 * sin(fracT * PI + 3.0 * simTime);
      float sliceTorZ = lerp(torZ, 0.0,   fracT * 0.65) + 4.0 * cos(fracT * PI + 2.6 * simTime);
      float sliceCoreR = torBaseCoreR + 28.0 * pow(fracT, 1.55);
      float sliceMaxR  = min(64.0, sliceCoreR * 3.1);
      renderVortexCrossSectionContours(sliceTorX, tornadoCutY, sliceTorZ, sliceCoreR, sliceMaxR, 1.0, swirlGain, "TORNADO");
    }
  }

  // Transparent water surface plane (drawn last with DISABLE_DEPTH_MASK so subsurface contours & vortex shine through)
  hint(DISABLE_DEPTH_MASK);
  fill(20, 155, 235, 42);
  stroke(85, 215, 255, 165);
  strokeWeight(1.5);
  beginShape(QUADS);
  vertex(-225, waterSurfY, -118);
  vertex(-18,  waterSurfY, -118);
  vertex(-18,  waterSurfY,  118);
  vertex(-225, waterSurfY,  118);
  endShape();
  hint(ENABLE_DEPTH_MASK);
}

// Helper: Draws a 3D building with architectural window bands along the street canyon
void drawUrbanBuilding(float bx, float groundY, float bz, float bw, float bh, float bd, color wallCol) {
  pushMatrix();
  translate(bx, groundY - bh * 0.5, bz);
  fill(wallCol);
  stroke(135, 160, 195, 210);
  strokeWeight(1.4);
  box(bw, bh, bd);

  // Illuminated skyscraper window bands
  stroke(255, 230, 130, 165);
  strokeWeight(1.6);
  for (float wy = -bh * 0.40; wy <= bh * 0.40; wy += 18.0) {
    line(-bw * 0.42, wy,  bd * 0.505, bw * 0.42, wy,  bd * 0.505);
    line(-bw * 0.42, wy, -bd * 0.505, bw * 0.42, wy, -bd * 0.505);
    line(-bw * 0.505, wy, -bd * 0.42, -bw * 0.505, wy, bd * 0.42);
    line( bw * 0.505, wy, -bd * 0.42,  bw * 0.505, wy, bd * 0.42);
  }
  popMatrix();
}

// Helper: Renders a Horizontal Cross-Section Plane with Rankine Velocity Contours & Tangential Contour Vectors
void renderVortexCrossSectionContours(float cx, float cy, float cz, float coreR, float maxR, float spinDir, float swirlGain, String tag) {
  int contourBands = 7;
  int segs = 32;

  pushMatrix();
  translate(cx, cy, cz);

  // 1. Filled Radial Velocity Contour Rings (Isotach Contours)
  for (int b = 0; b < contourBands; b++) {
    float rIn  = map(b, 0, contourBands, 2.0, maxR);
    float rOut = map(b + 1, 0, contourBands, 2.0, maxR);
    float rMid = 0.5 * (rIn + rOut);
    float vRatio = getRankineSpeedRatio(rMid, coreR);

    color bandCol = getContourVelocityColor(vRatio, 108);
    noStroke();
    fill(bandCol);
    beginShape(QUAD_STRIP);
    for (int j = 0; j <= segs; j++) {
      float th = map(j, 0, segs, 0, TWO_PI);
      vertex(rIn * cos(th),  0, rIn * sin(th));
      vertex(rOut * cos(th), 0, rOut * sin(th));
    }
    endShape();

    // Crisp isotach contour line at each band boundary
    noFill();
    stroke(getContourVelocityColor(getRankineSpeedRatio(rOut, coreR), 220));
    strokeWeight(1.2);
    beginShape();
    for (int j = 0; j <= segs; j++) {
      float th = map(j, 0, segs, 0, TWO_PI);
      vertex(rOut * cos(th), -0.4, rOut * sin(th));
    }
    endShape();
  }

  // Highlighted Peak-Velocity Vortex Core Ring (r = r_c)
  noFill();
  stroke(255, 75, 85, 245);
  strokeWeight(2.3);
  beginShape();
  for (int j = 0; j <= segs; j++) {
    float th = map(j, 0, segs, 0, TWO_PI);
    vertex(coreR * cos(th), -0.7, coreR * sin(th));
  }
  endShape();

  // 2. Tangential & Inflow Contour Velocity Vectors across the Cross-Section
  float[] vecRadii = {coreR * 0.55, coreR, lerp(coreR, maxR, 0.45), maxR * 0.88};
  int[] vecCounts  = {6, 10, 12, 12};

  for (int ringIdx = 0; ringIdx < vecRadii.length; ringIdx++) {
    float rad = vecRadii[ringIdx];
    if (rad > maxR) continue;
    float vRatio = getRankineSpeedRatio(rad, coreR);
    float arrowLen = constrain((12.0 + 20.0 * vRatio) * min(1.35, 0.75 + 0.35 * swirlGain), 10.0, 32.0);
    color vecCol = getContourVelocityColor(vRatio, 245);

    int count = vecCounts[ringIdx];
    for (int k = 0; k < count; k++) {
      float ang = map(k, 0, count, 0, TWO_PI) + simTime * 1.1 * spinDir;
      float px = rad * cos(ang);
      float pz = rad * sin(ang);

      // Tangential direction (-sin, +cos) * spinDir + slight inward suction
      float tx = -sin(ang) * spinDir - 0.14 * cos(ang);
      float tz =  cos(ang) * spinDir - 0.14 * sin(ang);
      float norm = sqrt(tx * tx + tz * tz);
      tx = (tx / norm) * arrowLen;
      tz = (tz / norm) * arrowLen;

      drawArrow3D(px, -1.2, pz, px + tx, -1.2, pz + tz, vecCol, (ringIdx == 1) ? 2.2 : 1.7);
    }
  }

  // 3. Vertical Cross-Section Velocity Profile Vectors along the Centerline Cut
  float profW = maxR * 0.95;
  stroke(255, 255, 255, 165);
  strokeWeight(1.4);
  line(-profW, 0, 0, profW, 0, 0);
  for (int s = -4; s <= 4; s++) {
    if (s == 0) continue;
    float rx = (float(s) / 4.0) * profW;
    float vRatio = getRankineSpeedRatio(abs(rx), coreR);
    float vyVec = -spinDir * (rx > 0 ? 1.0 : -1.0) * (8.0 + 18.0 * vRatio);
    drawArrow3D(rx, 0, 0, rx, vyVec, 0, getContourVelocityColor(vRatio, 230), 1.7);
  }

  popMatrix();
}

// ============================================================================
// 3D GEOMETRY & VECTOR ARROW HELPERS
// ============================================================================
void drawAxesHelper() {
  pushMatrix();
  translate(-235, 115, 110);
  strokeWeight(2.2);
  stroke(255, 80, 80);
  line(0, 0, 0, 32, 0, 0);
  stroke(80, 240, 120);
  line(0, 0, 0, 0, -32, 0);
  stroke(80, 160, 255);
  line(0, 0, 0, 0, 0, 32);
  popMatrix();
}

void drawArrow3D(float x1, float y1, float z1, float x2, float y2, float z2, color col, float weight) {
  stroke(col);
  strokeWeight(weight);
  line(x1, y1, z1, x2, y2, z2);

  PVector start = new PVector(x1, y1, z1);
  PVector end = new PVector(x2, y2, z2);
  PVector dir = PVector.sub(end, start);
  float len = dir.mag();
  if (len < 1.0) return;
  dir.normalize();

  PVector up = (abs(dir.y) < 0.9) ? new PVector(0, 1, 0) : new PVector(1, 0, 0);
  PVector side1 = dir.cross(up).normalize().mult(len * 0.22);
  PVector side2 = dir.cross(side1).normalize().mult(len * 0.22);
  PVector base = PVector.sub(end, PVector.mult(dir, len * 0.30));

  line(end.x, end.y, end.z, base.x + side1.x, base.y + side1.y, base.z + side1.z);
  line(end.x, end.y, end.z, base.x - side1.x, base.y - side1.y, base.z - side1.z);
  line(end.x, end.y, end.z, base.x + side2.x, base.y + side2.y, base.z + side2.z);
  line(end.x, end.y, end.z, base.x - side2.x, base.y - side2.y, base.z - side2.z);
}

void drawCylinderZ(float r, float h, int sides) {
  float halfH = h * 0.5;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= sides; i++) {
    float a = map(i, 0, sides, 0, TWO_PI);
    float x = r * cos(a);
    float y = r * sin(a);
    vertex(x, y, -halfH);
    vertex(x, y, halfH);
  }
  endShape();
}

// ============================================================================
// 2D OVERLAY HUD, SLIDERS, LEGENDS & TOUCH BUTTONS
// ============================================================================
String getReRegimeText() {
  if (reynoldsNumber < 2000) return "LAMINAR (Re < 2000)";
  else if (reynoldsNumber <= 4000) return "TRANSITION (2000-4000)";
  else return "TURBULENT (Re > 4000)";
}

void drawHUD() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  noLights();

  float pad = width * 0.020;
  float headerH = height * 0.094;

  // Top Header Panel
  fill(18, 26, 40, 240);
  noStroke();
  rect(0, 0, width, headerH);

  textAlign(LEFT, CENTER);
  float titleSize = constrain(min(width, height) * 0.0285, 13, 25);
  float subSize = constrain(min(width, height) * 0.0175, 10, 17);

  fill(255);
  textSize(titleSize);
  String screenTitle = "";
  if (currentScreen == 0) screenTitle = "1/5: 3D Flow Lines & Boundary Plane";
  else if (currentScreen == 1) screenTitle = "2/5: 3D Streamtube, Streamlines & Volume";
  else if (currentScreen == 2) screenTitle = "3/5: Cylinder Separation, Wake & Vortices";
  else if (currentScreen == 3) screenTitle = "4/5: Pipe 3D Paraboloid, Shear & Viscosity";
  else screenTitle = "5/5: Whirlpool, Water Vortex & Urban Tornado";
  text(screenTitle, pad, headerH * 0.34);

  boolean exactOneLine = (unifySteadyLines && isSteady && reynoldsNumber < 2000);
  fill(exactOneLine ? color(255, 225, 65) : (reynoldsNumber < 2000 ? color(80, 235, 145) : (reynoldsNumber <= 4000 ? color(255, 215, 65) : color(255, 110, 110))));
  textSize(subSize);
  String statusLine;
  if (exactOneLine && currentScreen == 0) {
    statusLine = "STEADY LAMINAR: Streamline = Pathline = Streakline (1 Exact Line)";
  } else if (currentScreen == 4) {
    statusLine = (isSteady ? "STEADY" : "UNSTEADY") + " | " + getReRegimeText() + " | Rankine Contour Vec";
  } else {
    statusLine = (isSteady ? "STEADY" : "UNSTEADY") + " | " + getReRegimeText() +
      (currentScreen == 3 ? (" | " + getPipeMaterialName()) : " | V Tangent to Streamline");
  }
  text(statusLine, pad, headerH * 0.72);

  // Layer sub-toggle buttons
  for (UIButton b : subButtons) {
    b.display();
  }

  // Screen 4 Pipe Material Buttons & Live Hydraulic Engineering Readout
  if (currentScreen == 3) {
    btnPipePlastic.active = (pipeMaterial == PIPE_PLASTIC);
    btnPipeCopper.active  = (pipeMaterial == PIPE_COPPER);
    btnPipeMetal.active   = (pipeMaterial == PIPE_METAL);

    btnPipePlastic.display();
    btnPipeCopper.display();
    btnPipeMetal.display();

    float eps = getPipeRoughnessMM();
    float f = getDarcyFrictionFactor(reynoldsNumber);
    float tauW = getWallShearStressPa();
    float vMean = getPipeMeanVelocityMS();

    fill(20, 30, 46, 220);
    noStroke();
    rect(pad, height * 0.191, width - pad * 2, height * 0.032, 6);
    fill(225, 240, 255);
    textAlign(CENTER, CENTER);
    textSize(constrain(min(width, height) * 0.017, 9, 15));
    String readout = "e=" + nf(eps, 0, 4) + "mm | f=" + nf(f, 0, 4) +
      " | V=" + nf(vMean, 0, 3) + "m/s | tau_w=" + nf(tauW, 0, 4) + "Pa";
    text(readout, width * 0.5, height * 0.207);
  }

  // Legend row above sliders
  drawLegendBox(pad, height * 0.676);

  // Bottom Control Deck Background
  fill(16, 23, 36, 242);
  noStroke();
  rect(0, height * 0.712, width, height * 0.288);

  // Update & draw sliders
  if (currentScreen == 3) {
    sliderSeedY.label = "Pipe Radial Probe r/R";
    sliderSeedZ.label = "Boundary Seed Z";
  } else if (currentScreen == 4) {
    sliderSeedY.label = "Section Cut Height";
    sliderSeedZ.label = "Vortex Core r_c";
  } else {
    sliderSeedY.label = "Boundary Seed Y";
    sliderSeedZ.label = "Boundary Seed Z";
  }
  sliderSeedY.val = seedY;
  sliderSeedZ.val = seedZ;
  sliderRe.val = reynoldsNumber;
  sliderRe.fillCol = (reynoldsNumber < 2000) ? color(60, 215, 135) : ((reynoldsNumber <= 4000) ? color(255, 200, 50) : color(255, 90, 95));

  String yValStr = (currentScreen == 3) ? nf(seedY / 95.0, 0, 2) : nf(seedY, 0, 0);
  String zValStr = (currentScreen == 4) ? (nf(getScreen5CoreScale(), 0, 2) + "x") : nf(seedZ, 0, 0);
  sliderSeedY.display(yValStr);
  sliderSeedZ.display(zValStr);
  sliderRe.display(nf(reynoldsNumber, 0, 0) + " (" + (reynoldsNumber < 2000 ? "Lam" : (reynoldsNumber <= 4000 ? "Trans" : "Turb")) + ")");

  // Update & draw 4 Flow Regime Buttons
  btnSteady.active    = isSteady;
  btnUnsteady.active  = !isSteady;
  btnLaminar.active   = (reynoldsNumber < 2000);
  btnTurbulent.active = (reynoldsNumber > 4000);

  btnSteady.display();
  btnUnsteady.display();
  btnLaminar.display();
  btnTurbulent.display();

  // Update & draw Action & Navigation Buttons
  btnWaterToggle.label = waterFlowOn ? "WATER: ON" : "WATER: OFF";
  btnWaterToggle.active = waterFlowOn;
  btnUnifySteadyLam.active = exactOneLine;
  btnAllPointsToggle.label = allBoundaryPoints ? "ALL PTS: ON" : "ALL PTS: OFF";
  btnAllPointsToggle.active = allBoundaryPoints;

  btnWaterToggle.display();
  btnUnifySteadyLam.display();
  btnAllPointsToggle.display();
  btnResetView.display();
  btnPrevScreen.display();
  btnNextScreen.display();

  hint(ENABLE_DEPTH_TEST);
}

void drawLegendBox(float x, float y) {
  float textSz = constrain(min(width, height) * 0.017, 9, 15);
  textSize(textSz);
  textAlign(LEFT, CENTER);

  if (currentScreen == 0) {
    drawLegendItem(x, y, color(255, 225, 40), "Stream");
    drawLegendItem(x + width * 0.19, y, color(255, 145, 35), "Tangent V");
    drawLegendItem(x + width * 0.42, y, color(255, 75, 75), "Path");
    drawLegendItem(x + width * 0.58, y, color(60, 235, 115), "Streak");
    drawLegendItem(x + width * 0.76, y, color(235, 90, 245), "Timeline");
  } else if (currentScreen == 1) {
    drawLegendItem(x, y, color(0, 215, 245), "Streamtube");
    drawLegendItem(x + width * 0.28, y, color(255, 225, 55), "Streamlines");
    drawLegendItem(x + width * 0.58, y, color(255, 130, 45), "Tangent V");
    drawLegendItem(x + width * 0.80, y, color(65, 210, 255), "Volume");
  } else if (currentScreen == 2) {
    drawLegendItem(x, y, color(255, 60, 60), "Stagnation");
    drawLegendItem(x + width * 0.30, y, color(255, 165, 50), "Separation");
    drawLegendItem(x + width * 0.62, y, color(215, 95, 255), "Vortex Tube");
  } else if (currentScreen == 3) {
    drawLegendItem(x, y, color(0, 235, 255), "Paraboloid u");
    drawLegendItem(x + width * 0.27, y, color(255, 80, 95), "Shear tau");
    drawLegendItem(x + width * 0.52, y, color(255, 195, 45), "|du/dr|");
    drawLegendItem(x + width * 0.72, y, color(215, 95, 255), "Visc mu_eff");
  } else {
    drawLegendItem(x, y, color(0, 215, 255), "Low V_theta");
    drawLegendItem(x + width * 0.27, y, color(110, 245, 95), "Mid Contour");
    drawLegendItem(x + width * 0.54, y, color(255, 60, 75), "Core V_max");
    drawLegendItem(x + width * 0.79, y, color(235, 145, 255), "Tornado");
  }
}

void drawLegendItem(float x, float y, color col, String label) {
  fill(col);
  noStroke();
  ellipse(x + 5, y, 9, 9);
  fill(235);
  text(label, x + 14, y);
}

// ============================================================================
// TOUCH / MOUSE INPUT HANDLING FOR ANDROID APDE
// ============================================================================
void mousePressed() {
  touchStartedOnUI = false;
  activeSlider = 0;

  // Screen 4 Pipe Material Buttons
  if (currentScreen == 3) {
    if (btnPipePlastic.contains(mouseX, mouseY)) {
      pipeMaterial = PIPE_PLASTIC;
      touchStartedOnUI = true;
      return;
    }
    if (btnPipeCopper.contains(mouseX, mouseY)) {
      pipeMaterial = PIPE_COPPER;
      touchStartedOnUI = true;
      return;
    }
    if (btnPipeMetal.contains(mouseX, mouseY)) {
      pipeMaterial = PIPE_METAL;
      touchStartedOnUI = true;
      return;
    }
  }

  // Check Sliders
  if (sliderSeedY.contains(mouseX, mouseY)) {
    activeSlider = 1;
    touchStartedOnUI = true;
    seedY = sliderSeedY.mapX(mouseX);
    updateSeedOrigins();
    return;
  }
  if (sliderSeedZ.contains(mouseX, mouseY)) {
    activeSlider = 2;
    touchStartedOnUI = true;
    seedZ = sliderSeedZ.mapX(mouseX);
    updateSeedOrigins();
    return;
  }
  if (sliderRe.contains(mouseX, mouseY)) {
    activeSlider = 3;
    touchStartedOnUI = true;
    reynoldsNumber = sliderRe.mapX(mouseX);
    if (reynoldsNumber >= 2000) unifySteadyLines = false;
    return;
  }

  // Check 4 Flow Regime Buttons
  if (btnSteady.contains(mouseX, mouseY)) {
    isSteady = true;
    resetAllTrails();
    touchStartedOnUI = true;
    return;
  }
  if (btnUnsteady.contains(mouseX, mouseY)) {
    isSteady = false;
    unifySteadyLines = false;
    resetAllTrails();
    touchStartedOnUI = true;
    return;
  }
  if (btnLaminar.contains(mouseX, mouseY)) {
    reynoldsNumber = 1000.0;
    resetAllTrails();
    touchStartedOnUI = true;
    return;
  }
  if (btnTurbulent.contains(mouseX, mouseY)) {
    reynoldsNumber = 6500.0;
    unifySteadyLines = false;
    resetAllTrails();
    touchStartedOnUI = true;
    return;
  }

  // Check Action & Navigation Buttons
  if (btnWaterToggle.contains(mouseX, mouseY)) {
    waterFlowOn = !waterFlowOn;
    touchStartedOnUI = true;
    return;
  }

  // Dedicated Button: "1 LINE: S+L" -> Sets Steady + Laminar and merges Stream, Path & Streak into 1 exact line
  if (btnUnifySteadyLam.contains(mouseX, mouseY)) {
    if (!unifySteadyLines || !isSteady || reynoldsNumber >= 2000) {
      isSteady = true;
      reynoldsNumber = 1000.0;
      unifySteadyLines = true;
      s1Streamline = true;
      s1Pathline   = true;
      s1Streakline = true;
      if (currentScreen != 0) {
        currentScreen = 0;
      }
      buildSubButtons();
      populateUnifiedSteadyLaminarLines();
    } else {
      unifySteadyLines = false;
      resetAllTrails();
    }
    touchStartedOnUI = true;
    return;
  }

  if (btnAllPointsToggle.contains(mouseX, mouseY)) {
    allBoundaryPoints = !allBoundaryPoints;
    resetAllTrails();
    touchStartedOnUI = true;
    return;
  }
  if (btnResetView.contains(mouseX, mouseY)) {
    rotX = -0.24;
    rotY = 0.34;
    zoomFactor = 1.0;
    seedY = 0.0;
    seedZ = 0.0;
    unifySteadyLines = false;
    initSimulation();
    touchStartedOnUI = true;
    return;
  }
  if (btnPrevScreen.contains(mouseX, mouseY)) {
    currentScreen = (currentScreen - 1 + TOTAL_SCREENS) % TOTAL_SCREENS;
    buildSubButtons();
    touchStartedOnUI = true;
    return;
  }
  if (btnNextScreen.contains(mouseX, mouseY)) {
    currentScreen = (currentScreen + 1) % TOTAL_SCREENS;
    buildSubButtons();
    touchStartedOnUI = true;
    return;
  }

  // Check top layer toggles
  for (int i = 0; i < subButtons.size(); i++) {
    UIButton b = subButtons.get(i);
    if (b.contains(mouseX, mouseY)) {
      touchStartedOnUI = true;
      b.active = !b.active;
      syncSubStates(i, b.active);
      return;
    }
  }
}

void mouseDragged() {
  if (activeSlider == 1) {
    seedY = sliderSeedY.mapX(mouseX);
    updateSeedOrigins();
    return;
  }
  if (activeSlider == 2) {
    seedZ = sliderSeedZ.mapX(mouseX);
    updateSeedOrigins();
    return;
  }
  if (activeSlider == 3) {
    reynoldsNumber = sliderRe.mapX(mouseX);
    if (reynoldsNumber >= 2000) unifySteadyLines = false;
    return;
  }

  if (!touchStartedOnUI) {
    float dx = mouseX - pmouseX;
    float dy = mouseY - pmouseY;
    rotY += dx * 0.008;
    rotX = constrain(rotX - dy * 0.008, -HALF_PI + 0.1, HALF_PI - 0.1);
  }
}

void mouseReleased() {
  activeSlider = 0;
}

void syncSubStates(int index, boolean val) {
  if (currentScreen == 0) {
    if (index == 0) s1TangentVec = val;
    else if (index == 1) s1FieldVec = val;
    else if (index == 2) s1Streamline = val;
    else if (index == 3) s1Pathline = val;
    else if (index == 4) s1Streakline = val;
    else if (index == 5) s1Timeline = val;
    else if (index == 6) s1Water = val;
  } else if (currentScreen == 1) {
    if (index == 0) s2TubeWall = val;
    else if (index == 1) s2InternalLines = val;
    else if (index == 2) s2FlowVolume = val;
    else if (index == 3) s2TangentVec = val;
  } else if (currentScreen == 2) {
    if (index == 0) s3CylinderWake = val;
    else if (index == 1) s3VortexTubes = val;
    else if (index == 2) s3Separation = val;
    else if (index == 3) s3Vectors = val;
  } else if (currentScreen == 3) {
    if (index == 0) s4PipeProfile = val;
    else if (index == 1) s4Paraboloid3D = val;
    else if (index == 2) s4ShearStress = val;
    else if (index == 3) s4ViscGrad = val;
    else if (index == 4) s4HGLEGL = val;
    else if (index == 5) s4FlowNetBL = val;
  } else if (currentScreen == 4) {
    if (index == 0) s5Whirlpool = val;
    else if (index == 1) s5WaterVortex = val;
    else if (index == 2) s5Tornado = val;
    else if (index == 3) s5Buildings = val;
    else if (index == 4) s5Contours = val;
  }
}

// ============================================================================
// DATA STRUCTURES, SEED SOURCE, SLIDER & BUTTON CLASSES
// ============================================================================
class SeedSource {
  PVector origin;
  PVector pathPos;
  ArrayList<PVector> pathHistory;
  ArrayList<StreakParticle> streakList;
  boolean isPrimary;

  SeedSource(float x, float y, float z, boolean isPrimary) {
    this.origin = new PVector(x, y, z);
    this.pathPos = origin.copy();
    this.pathHistory = new ArrayList<PVector>();
    this.streakList = new ArrayList<StreakParticle>();
    this.isPrimary = isPrimary;
    this.pathHistory.add(pathPos.copy());
  }

  void setOrigin(float x, float y, float z) {
    origin.set(x, y, z);
    pathPos.set(x, y, z);
    pathHistory.clear();
    pathHistory.add(pathPos.copy());
  }

  void reset() {
    pathPos.set(origin.x, origin.y, origin.z);
    pathHistory.clear();
    pathHistory.add(pathPos.copy());
    streakList.clear();
  }

  void populateSteadyLaminarLine() {
    pathHistory.clear();
    streakList.clear();
    PVector p = origin.copy();
    float dtStep = 0.045;
    int steps = 0;
    while (p.x <= 220 && abs(p.y) <= 108 && abs(p.z) <= 108 && steps < 140) {
      pathHistory.add(p.copy());
      streakList.add(new StreakParticle(p.x, p.y, p.z));
      if (steps == 35) {
        pathPos.set(p.x, p.y, p.z);
      }
      p = advectRK4(p, 0.0, dtStep);
      steps++;
    }
    if (steps <= 35) {
      pathPos.set(origin.x, origin.y, origin.z);
    }
  }

  void update(float dt, float t, boolean spawnStreak) {
    pathPos = advectRK4(pathPos, t, dt);
    if (!unifySteadyLines) {
      pathHistory.add(pathPos.copy());
    }
    if (pathPos.x > 220 || abs(pathPos.y) > 108 || abs(pathPos.z) > 108) {
      pathPos.set(origin.x, origin.y, origin.z);
      if (!unifySteadyLines) {
        pathHistory.clear();
        pathHistory.add(pathPos.copy());
      }
    }

    if (spawnStreak) {
      streakList.add(new StreakParticle(origin.x, origin.y, origin.z));
    }
    for (int i = streakList.size() - 1; i >= 0; i--) {
      StreakParticle sp = streakList.get(i);
      sp.pos = advectRK4(sp.pos, t, dt);
      if (sp.pos.x > 220 || abs(sp.pos.y) > 108 || abs(sp.pos.z) > 108) {
        streakList.remove(i);
      }
    }
  }
}

class WaterParticle {
  PVector pos;
  WaterParticle(float x, float y, float z) { pos = new PVector(x, y, z); }
}

class StreakParticle {
  PVector pos;
  StreakParticle(float x, float y, float z) { pos = new PVector(x, y, z); }
}

class TimelineParticle {
  PVector pos;
  TimelineParticle(float x, float y, float z) { pos = new PVector(x, y, z); }
}

class TubeParticle {
  float x, radialRatio, theta, phase;
  TubeParticle(float x, float radialRatio, float theta, float phase) {
    this.x = x;
    this.radialRatio = radialRatio;
    this.theta = theta;
    this.phase = phase;
  }
}

class PipeParticle {
  float x, rNorm, zNorm, phase;
  PipeParticle(float x, float rNorm, float zNorm, float phase) {
    this.x = x;
    this.rNorm = rNorm;
    this.zNorm = zNorm;
    this.phase = phase;
  }
}

class WakeParticle {
  PVector pos;
  WakeParticle(float x, float y, float z) { pos = new PVector(x, y, z); }
  void update(float dt, float t, boolean steady, float turb) {
    float u = 90.0;
    float v = 0.0;
    float d = sqrt(pos.x * pos.x + pos.y * pos.y);
    if (d < 52.0 && pos.x < 18) {
      float push = (pos.y >= 0) ? 1.0 : -1.0;
      v = push * 120.0;
      u = 45.0;
    } else if (pos.x > 28 && abs(pos.y) < 48) {
      u = 55.0;
      float amp = (!steady || turb > 0.1) ? (22.0 + 36.0 * turb) : 10.0;
      v = amp * sin(0.06 * pos.x - 4.2 * t);
    }
    pos.x += u * dt;
    pos.y += v * dt;
    if (pos.x > 250) {
      pos.x = -150;
      pos.y = random(-85, 85);
      pos.z = random(-50, 50);
    }
  }
}

class ChannelWaterParticle {
  PVector pos;
  float localSpeed;

  ChannelWaterParticle(float x, float y, float z) {
    pos = new PVector(x, y, z);
    localSpeed = 60.0;
  }

  void update(float dt, float t, float swirlGain, float coreScale, float turb) {
    // Base flowing current along +z in the water channel
    float vx = 0.0;
    float vy = 0.0;
    float vz = 48.0 * (0.85 + 0.35 * turb);

    // 1. Whirlpool swirl & downward suction at (-152, -42)
    if (s5Whirlpool) {
      float dx1 = pos.x - (-152.0);
      float dz1 = pos.z - (-42.0);
      float d1 = sqrt(dx1 * dx1 + dz1 * dz1);
      if (d1 < 56.0 && d1 > 2.5) {
        float rc1 = 11.0 * coreScale;
        float vTan1 = 92.0 * swirlGain * getRankineSpeedRatio(d1, rc1);
        vx += (dz1 / d1) * vTan1 - (dx1 / d1) * 14.0;
        vz += (-dx1 / d1) * vTan1 - (dz1 / d1) * 14.0;
        vy += 22.0 * exp(-d1 / 18.0);
      } else if (d1 <= 2.5) {
        pos.x = random(-218, -22);
        pos.y = random(22, 48);
        pos.z = -115;
        return;
      }
    }

    // 2. Submerged Water Vortex swirl at (-78, +44)
    if (s5WaterVortex) {
      float dx2 = pos.x - (-78.0);
      float dz2 = pos.z - 44.0;
      float d2 = sqrt(dx2 * dx2 + dz2 * dz2);
      if (d2 < 50.0 && d2 > 2.0) {
        float rc2 = 10.5 * coreScale;
        float vTan2 = 88.0 * swirlGain * getRankineSpeedRatio(d2, rc2);
        vx += (-dz2 / d2) * vTan2;
        vz += ( dx2 / d2) * vTan2;
      }
    }

    pos.x = constrain(pos.x + vx * dt, -220, -20);
    pos.y = constrain(pos.y + vy * dt, 22, 84);
    pos.z += vz * dt;
    localSpeed = sqrt(vx * vx + vz * vz);

    if (pos.z > 116) {
      pos.z = -116;
      pos.x = random(-218, -22);
      pos.y = random(22, 82);
    }
  }
}

class TornadoDebrisParticle {
  float r, theta, y;

  TornadoDebrisParticle(float r, float theta, float y) {
    this.r = r;
    this.theta = theta;
    this.y = y;
  }

  void update(float dt, float t, float swirlGain, float coreScale, float turb) {
    float frac = constrain((22.0 - y) / 154.0, 0.0, 1.0);
    float targetR = (11.0 * coreScale + 34.0 * pow(frac, 1.55)) * random(0.85, 1.35);
    r = lerp(r, targetR, 2.5 * dt);
    float omega = (3.8 + 2.8 * turb) * swirlGain / max(0.35, 0.4 + frac);
    theta += omega * dt;
    y -= (24.0 + 18.0 * turb) * dt;
    if (y < -128.0) {
      y = 21.0;
      r = random(8.0, 26.0 * coreScale);
    }
  }
}

class UISlider {
  float x, y, w, h;
  String label;
  float minVal, maxVal, val;
  color fillCol;

  UISlider(float x, float y, float w, float h, String label, float minVal, float maxVal, float val, color fillCol) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.label = label;
    this.minVal = minVal;
    this.maxVal = maxVal;
    this.val = val;
    this.fillCol = fillCol;
  }

  boolean contains(float px, float py) {
    return (px >= x && px <= x + w && py >= y - 4 && py <= y + h + 4);
  }

  float mapX(float px) {
    float norm = constrain((px - x) / w, 0.0, 1.0);
    return lerp(minVal, maxVal, norm);
  }

  void display(String valText) {
    fill(32, 42, 60);
    stroke(95, 115, 145);
    strokeWeight(1.4);
    rect(x, y, w, h, 8);

    float norm = constrain((val - minVal) / (maxVal - minVal), 0.0, 1.0);
    noStroke();
    fill(fillCol, 155);
    rect(x + 2, y + 2, max(6, (w - 4) * norm), h - 4, 6);

    float thumbX = x + norm * w;
    stroke(255);
    strokeWeight(2.5);
    line(thumbX, y + 3, thumbX, y + h - 3);

    fill(255);
    textAlign(CENTER, CENTER);
    float fs = constrain(min(w * 0.09, h * 0.38), 10, 17);
    textSize(fs);
    text(label + ": " + valText, x + w * 0.5, y + h * 0.5);
  }
}

class UIButton {
  float x, y, w, h;
  String label;
  boolean active;
  color activeCol;

  UIButton(float x, float y, float w, float h, String label, boolean active, color activeCol) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.label = label;
    this.active = active;
    this.activeCol = activeCol;
  }

  boolean contains(float px, float py) {
    return (px >= x && px <= x + w && py >= y && py <= y + h);
  }

  void display() {
    if (active) {
      fill(activeCol);
      stroke(255, 225);
    } else {
      fill(38, 48, 68);
      stroke(100, 120, 150);
    }
    strokeWeight(1.5);
    rect(x, y, w, h, 8);

    fill(active ? color(10, 15, 22) : color(230));
    textAlign(CENTER, CENTER);
    float fs = constrain(min(w * 0.145, h * 0.34), 8.5, 16);
    textSize(fs);
    text(label, x + w * 0.5, y + h * 0.5);
  }
}
