# spec-tamper — ISTL-7787 · reference: frozen RED specs (2026-10-21T16:04:28+03:00), else origin/main

## 🔴 TAMPERED? `src/app/modules/search-filters/components/filters-range/filters-range.component.spec.ts` vs frozen RED — assertion rewritten: expect(el(ownedMin).value).toBe('');

```diff
@@ -726,6 +726,8 @@
+      fixture.componentRef.setInput('minPlaceholder', 'Min years');
+      fixture.detectChanges();
@@ -734,65 +736,41 @@
-    describe('When the unedited Max blurs in a later task and writeValue(null) arrives in that same task', () => {
-      beforeEach(async () => {
-        await nextMacrotask();
-        blur(ownedMax);
+    describe('When Reset all blanks the shown bound with clearShownBounds() and then writeValue(null), with no wait after the blur', () => {
+      it('should blank Min, show its placeholder and keep the min handle on 0', () => {
+        fixture.componentInstance.clearShownBounds();
-      });
-      it('should blank Min with both handles on the edges', () => {
+        expect(el(ownedMin).placeholder).toBe('Min years');
-        expect(handleNow(ownedMaxHandle)).toBe('8');
-    describe('When Reset all writeValue(null) lands in a later macrotask, with no Tab to another field', () => {
-      it('should blank the Min field (a Reset, not the commit echo)', async () => {
+    describe('When clearShownBounds() is called before writeValue(null) in a later macrotask', () => {
+      it('should blank Min, show its placeholder and keep the min handle on 0', async () => {
+        fixture.componentInstance.clearShownBounds();
+        expect(el(ownedMin).placeholder).toBe('Min years');
+        expect(handleNow(ownedMinHandle)).toBe('0');
-    describe('When Reset all writeValue(null) lands in a later task that starts before any timer of the component', () => {
-      const nextMessageTask = (): Promise<void> =>
-        new Promise<void>(resolve => {
-          const channel = new MessageChannel();
-          channel.port1.onmessage = (): void => {
-            channel.port1.close();
-            resolve();
-          };
-          channel.port2.postMessage(null);
-        });
-
-      beforeEach(() => {
-        vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
-        mount(OWNED);
-        type(ownedMin, '-5');
-        blur(ownedMin);
-      });
-
-      afterEach(() => vi.useRealTimers());
-
-      it('should blank the Min field regardless of how soon the Reset comes', async () => {
-        expect(el(ownedMin).value).toBe('0');
-
-        await nextMessageTask();
+    describe('When writeValue(null) arrives after the dirty blur without clearShownBounds()', () => {
+      it('should keep the shown 0 in the same task', () => {
-        expect(el(ownedMin).value).toBe('');
-        expect(handleNow(ownedMinHandle)).toBe('0');
+        expect(el(ownedMin).value).toBe('0');
-    });
-    describe('When writeValue(null) echoes synchronously right after the dirty blur (same task)', () => {
-      it('should keep the committed 0 (round-trip of the commit)', () => {
+      it('should keep the shown 0 in a later macrotask', async () => {
+        await nextMacrotask();
```

