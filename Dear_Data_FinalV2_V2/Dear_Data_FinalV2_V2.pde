Table soundTable;
int displayLimit = 5;
float fadeMode = 0.0;
float currentAlpha = 255.0;

int hoveredIndex = -1;
int selectedIndex = -1;
float[] hoverAmount;  

void setup() {
  size(1100, 750);
  soundTable = loadTable("sound_dataa.csv", "header");
  hoverAmount = new float[soundTable.getRowCount()];
}

void draw() {
  background(8, 10, 18);

  // stars
  fill(60, 70, 100);
  noStroke();
  for (int i = 0; i < 132; i++) {
    float starX = (i * 137.5) % width;
    float starY = (i * 93.3) % height;
    ellipse(starX, starY, (i % 3) + 1, (i % 3) + 1);
  }

  // time labels
  fill(160, 180, 220);
  textAlign(CENTER, CENTER);
  textSize(12);
  text("08:00", 120, 35);
  text("12:00", 480, 35);
  text("18:00", 1020, 35);

  // vertical grid
  stroke(30, 40, 70, 150);
  strokeWeight(1);
  for (float xPos = 120; xPos <= 1020; xPos += 90) {
    line(xPos, 50, xPos, 700);
  }

  
  float targetAlpha = 255.0;
  if (fadeMode == 1.0) {
    targetAlpha = 30.0;
  }
  currentAlpha = currentAlpha + (targetAlpha - currentAlpha) * 0.1;

  int maxRows = displayLimit;
  if (maxRows > soundTable.getRowCount()) {
    maxRows = soundTable.getRowCount();
  }
  if (selectedIndex >= maxRows) {
    selectedIndex = -1;
  }

  
  hoveredIndex = -1;
  for (int i = maxRows - 1; i >= 0; i--) {
    TableRow row = soundTable.getRow(i);
    float px = getPlanetX(row);
    float py = getPlanetY(row);
    float ps = getPlanetSize(row);
    if (dist(mouseX, mouseY, px, py) < ps / 2.0 + 6.0) {
      hoveredIndex = i;
      break;
    }
  }
  if (hoveredIndex != -1) {
    cursor(HAND);
  } else {
    cursor(ARROW);
  }

  // ease hover animation
  for (int i = 0; i < hoverAmount.length; i++) {
    float target = 0.0;
    if (i == hoveredIndex) {
      target = 1.0;
    }
    hoverAmount[i] = hoverAmount[i] + (target - hoverAmount[i]) * 0.2;
  }

  
  boolean[] dayShown = new boolean[32];
  for (int i = 0; i < maxRows; i++) {
    int d = int(soundTable.getRow(i).getFloat("day"));
    if (d >= 0 && d < 32) {
      dayShown[d] = true;
    }
  }
  for (int d = 1; d < 32; d++) {
    if (dayShown[d]) {
      float y = 70.0 + ((d - 1.0) * 40.0);

      fill(180, 200, 230);
      noStroke();
      textSize(11);
      textAlign(RIGHT, CENTER);
      text("Day " + d, 80, y);

      stroke(45, 60, 100, 150);
      strokeWeight(1);
      line(110, y, 1030, y);
    }
  }


  for (int i = 0; i < maxRows; i++) {
    if (i != hoveredIndex && i != selectedIndex) {
      drawPlanet(i);
    }
  }
  if (selectedIndex != -1 && selectedIndex != hoveredIndex) {
    drawPlanet(selectedIndex);
  }
  if (hoveredIndex != -1) {
    drawPlanet(hoveredIndex);
  }

  if (selectedIndex != -1) {
    drawInfoCard(selectedIndex);
  }


  fill(140, 160, 200);
  noStroke();
  textSize(11);
  textAlign(CENTER, CENTER);
  text("Click a planet for details | Click empty space or SPACE to launch | Press 'f' to toggle fade (" + maxRows + " / " + soundTable.getRowCount() + " planets)", 550, 725);
}



float getPlanetX(TableRow row) {
  float totalHours = (row.getFloat("hour") - 8.0) + (row.getFloat("minute") / 60.0);
  return 120.0 + (totalHours * 90.0);
}

float getPlanetY(TableRow row) {
  return 70.0 + ((row.getFloat("day") - 1.0) * 40.0);
}

float getPlanetSize(TableRow row) {
  return row.getFloat("volume") * 4.0 + 5.0;
}

color getCategoryColor(float soundCategory) {
  if (soundCategory == 1.0) return color(255, 90, 70);
  if (soundCategory == 2.0) return color(255, 220, 80);
  if (soundCategory == 3.0) return color(100, 190, 255);
  if (soundCategory == 4.0) return color(210, 120, 255);
  return color(200, 200, 200);
}



void drawPlanet(int i) {
  TableRow row = soundTable.getRow(i);

  float distress = row.getFloat("distress");
  color c = getCategoryColor(row.getFloat("category"));

  float x = getPlanetX(row);
  float y = getPlanetY(row);
  float h = hoverAmount[i];
  boolean isSelected = (i == selectedIndex);

 
  float alpha = 255.0;
  if (i < displayLimit - 5) {
    alpha = currentAlpha;
  }
  alpha = lerp(alpha, 255.0, h);
  if (isSelected) {
    alpha = 255.0;
  }

  float planetSize = getPlanetSize(row) * (1.0 + 0.4 * h);


  fill(c, alpha * (0.2 + 0.15 * h));
  noStroke();
  ellipse(x, y, planetSize + 14 + 12 * h, planetSize + 14 + 12 * h);

 
  if (h > 0.02) {
    noFill();
    stroke(c, alpha * 0.8 * h);
    strokeWeight(1.5);
    float pulse = 8 + 4 * sin(frameCount * 0.15);
    ellipse(x, y, planetSize + 14 + pulse, planetSize + 14 + pulse);
  }


  if (isSelected) {
    noFill();
    stroke(255, 230);
    strokeWeight(1.5);
    ellipse(x, y, planetSize + 22, planetSize + 22);
  }

 
  fill(c, alpha);
  stroke(255, alpha * 0.9);
  strokeWeight(distress * 0.6);
  ellipse(x, y, planetSize, planetSize);

  fill(255, alpha * 0.4);
  noStroke();
  ellipse(x - 2, y - 2, planetSize * 0.3, planetSize * 0.3);


  fill(220, 230, 255, alpha);
  textSize(8);
  textAlign(CENTER, CENTER);
  text(i + 1, x, y - planetSize / 2 - 10);

 
  if (h > 0.5 && !isSelected) {
    fill(255, 255 * h);
    textSize(9);
    text("click me", x, y + planetSize / 2 + 12);
  }
}



void drawInfoCard(int i) {
  TableRow row = soundTable.getRow(i);

  String soundName = row.getString("sound");
  int day = int(row.getFloat("day"));
  int hr = int(row.getFloat("hour"));
  int mn = int(row.getFloat("minute"));
  float volume = row.getFloat("volume");
  float distress = row.getFloat("distress");
  color c = getCategoryColor(row.getFloat("category"));

  float px = getPlanetX(row);
  float py = getPlanetY(row);
  float ps = getPlanetSize(row) * 1.4;

  float w = 250;
  float h = 112;

 
  float cx = px + ps / 2 + 20;
  if (cx + w > width - 10) {
    cx = px - ps / 2 - 20 - w;
  }
  float cy = constrain(py - h / 2, 50, height - h - 45);


  stroke(c, 180);
  strokeWeight(1);
  if (cx > px) {
    line(px + ps / 2, py, cx, constrain(py, cy + 10, cy + h - 10));
  } else {
    line(px - ps / 2, py, cx + w, constrain(py, cy + 10, cy + h - 10));
  }


  fill(14, 18, 32, 240);
  stroke(c);
  strokeWeight(1.5);
  rect(cx, cy, w, h, 8);


  fill(c);
  noStroke();
  textAlign(LEFT, TOP);
  textSize(15);
  text(soundName, cx + 14, cy + 12);


  fill(180, 200, 230);
  textSize(11);
  text("Planet " + (i + 1) + "  |  Day " + day + "  |  " + nf(hr, 2) + ":" + nf(mn, 2), cx + 14, cy + 36);

 
  fill(140, 160, 200);
  text("Volume", cx + 14, cy + 60);
  drawBar(cx + 80, cy + 63, volume, 4, c);

  fill(140, 160, 200);
  text("Distress", cx + 14, cy + 84);
  drawBar(cx + 80, cy + 87, distress, 5, c);

  textAlign(CENTER, CENTER);
}

void drawBar(float bx, float by, float value, float maxValue, color c) {
  float segW = 24;
  for (int s = 0; s < maxValue; s++) {
    if (s < value) {
      fill(c);
    } else {
      fill(40, 50, 80);
    }
    noStroke();
    rect(bx + s * (segW + 3), by - 5, segW, 10, 3);
  }
}



void keyPressed() {
  if (key == ' ') {
    handleClicks();
  }
  if (key == 'f' || key == 'F') {
    if (fadeMode == 0.0) {
      fadeMode = 1.0;
    } else {
      fadeMode = 0.0;
    }
  }
}

void mousePressed() {
  if (hoveredIndex != -1) {
  
    if (selectedIndex == hoveredIndex) {
      selectedIndex = -1;
    } else {
      selectedIndex = hoveredIndex;
    }
  } else {
   
    selectedIndex = -1;
    handleClicks();
  }
}

void handleClicks() {
  if (displayLimit >= soundTable.getRowCount()) {
    displayLimit = 5;
  } else {
    displayLimit = displayLimit + 5;
    if (displayLimit > soundTable.getRowCount()) {
      displayLimit = soundTable.getRowCount();
    }
  }
}
