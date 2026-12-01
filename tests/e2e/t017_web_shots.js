// T017 网页版三尺寸截图与触控/画质走查（iPad 横屏 / iPad 竖屏 / 手机横屏 / 手机竖屏）
const { chromium } = require('playwright');
const fs = require('fs');
const OUT = process.env.WEB_SHOT_OUT || '/tmp/web_shots';
fs.mkdirSync(OUT, { recursive: true });
const GAME = 'http://localhost:8077/index.html?api=http://localhost:8099/exec';

const VIEWPORTS = [
  { name: 'ipad_land', width: 1024, height: 768, hasTouch: true },
  { name: 'ipad_port', width: 768, height: 1024, hasTouch: true },
  { name: 'phone_land', width: 844, height: 390, hasTouch: true },
  { name: 'phone_port', width: 390, height: 844, hasTouch: true },
];

(async () => {
  const browser = await chromium.launch({
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  });
  for (const vp of VIEWPORTS) {
    const ctx = await browser.newContext({
      viewport: { width: vp.width, height: vp.height },
      hasTouch: vp.hasTouch,
      isMobile: vp.name.startsWith('phone'),
    });
    const page = await ctx.newPage();
    const errs = [];
    page.on('pageerror', (e) => errs.push(e.message));
    page.on('console', (m) => { if (m.type() === 'error') errs.push(m.text()); });

    await page.goto(GAME);
    await page.waitForSelector('canvas');
    await page.waitForTimeout(7000);
    const box = await page.locator('canvas').boundingBox();
    console.log(`WEB_VP|${vp.name}|vp=${vp.width}x${vp.height}|canvas=${box ? `${Math.round(box.width)}x${Math.round(box.height)}@${Math.round(box.x)},${Math.round(box.y)}` : 'NONE'}|errs=${errs.length}`);
    await page.screenshot({ path: `${OUT}/web_${vp.name}_01_auth.png` });

    // 横屏尺寸进一步进入选人 / 小镇 / 局内战斗，检查触控 UI 与 WebP 画质
    if (vp.name === 'ipad_land' || vp.name === 'phone_land') {
      await page.keyboard.type('Tester1');
      await page.keyboard.press('Tab');
      await page.keyboard.type('2468');
      await page.keyboard.press('Enter');
      await page.waitForTimeout(4000);
      await page.screenshot({ path: `${OUT}/web_${vp.name}_02_chars.png` });
      await page.keyboard.press('Enter');
      await page.waitForTimeout(3500);
      if (box) {
        await page.touchscreen.tap(box.x + box.width * 0.2, box.y + box.height * 0.7);
        await page.waitForTimeout(1500);
      }
      await page.screenshot({ path: `${OUT}/web_${vp.name}_03_town.png` });

      // 直接站到驿卒面前并进入黑风寨战斗，检查局内触控按钮与 WebP 画质
      await page.goto(GAME + '&npc=clerk');
      await page.waitForSelector('canvas');
      await page.waitForTimeout(7000);
      await page.keyboard.press('Enter');
      await page.waitForTimeout(3000);
      await page.keyboard.press('e');
      await page.waitForTimeout(900);
      await page.keyboard.press('1');
      await page.waitForTimeout(700);
      await page.keyboard.press('1');
      await page.waitForTimeout(1500);
      await page.keyboard.press('Enter');
      await page.waitForTimeout(4500);
      if (box) {
        await page.touchscreen.tap(box.x + box.width * 0.2, box.y + box.height * 0.7);
        await page.waitForTimeout(1500);
      }
      await page.screenshot({ path: `${OUT}/web_${vp.name}_04_play.png` });
    }
    await ctx.close();
  }
  await browser.close();
})();
