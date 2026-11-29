### بخش اول: کالبدشکافی کامل پله ۵ (Generator، Driver و الگوی Producer/Consumer)

تا پله‌ی ۴، ما دو تا دنیای کاملاً جدا ساختیم:
1. **دنیای سخت‌افزار (Static):** ماژول‌ها، سیم‌ها و `interface` که با کلاک (`@(posedge clk)`) جلو می‌رن و از اول شبیه‌سازی تا آخرش سر جاشون ثابته.
2. **دنیای نرم‌افزار/تراکنش‌ها (Dynamic):** کلاس `Transaction` که هیچ درکی از کلاک و سیم نداره؛ فقط یه بسته‌ی اطلاعاتیه که می‌گه «بیا عدد $A$ و $B$ رو با هم جمع کن».

حالا توی **پله‌ی ۵** می‌خوایم این دو تا دنیا رو به هم وصل کنیم. اگر بخوایم هم تولید دیتا و هم تزریق به پین‌ها رو توی یه کلاس انجام بدیم، کد به‌شدت شلوغ و غیرقابل استفاده مجدد می‌شه. برای همین در متدولوژی‌های استاندارد (مثل UVM و Layered TB)، از الگوی مهندسی **Producer / Consumer (تولیدکننده / مصرف‌کننده)** استفاده می‌کنیم:

+-------------------+          Mailbox (FIFO)          +-------------------+          Virtual Interface         +---------+
|     GENERATOR     |  tr.copy()  +---+---+---+  get() |      DRIVER       |  @(drv_cb)   ===================>  |   DUT   |
| (Pure High-Level) | ----------> |Pkt|Pkt|Pkt| -----> | (Pin-Level BFM)   |              start, in_data, rst_n | (Logic) |
+-------------------+    put()    +---+---+---+        +-------------------+              <===================  +---------+
   No Clock! (0ns)                                       Clocked! (@drv_cb)                       done

---

#### ۱. لوله‌ی ارتباطی: `mailbox` چیست و چرا Parameterized؟
توی SystemVerilog، کلاس‌ها برای اینکه به هم داده پاس بدن و همگام (Synchronize) بشن، از یه ساختار توکار به اسم `mailbox` استفاده می‌کنن.
* **ماهیت:** دقیقاً مثل یه صف **FIFO** (اولین ورودی، اولین خروجی) عمل می‌کنه که Thread-Safe هست.
* **دو متد اصلی:**
  * `mbx.put(item)`: یه بسته می‌ندازه تهِ صف.
  * `mbx.get(item)`: منتظر می‌مونه تا یه بسته توی صف بیاد، برش می‌داره و بهت می‌ده. **(نکته‌ی طلایی: متد `get()` از نوع Blocking یا مسدودکننده است؛ یعنی اگه صف خالی باشه، Driver خودش متوقف می‌شه و الکی CPU رو درگیر نمی‌کنه تا زمانی که Generator یه بسته‌ی جدید بندازه تو صف!)**
* **نکته‌ی حرفه‌ای (Type-Safety):** همیشه میل‌باکس رو به صورت پارامتریک تعریف کن:
  ```systemverilog
  mailbox #(<dut>_transaction) gen2drv_mbx;
  ```
  اگر `type` رو جلوش ننویسی (Untyped mailbox)، هر متغیری رو می‌شه انداخت توش و موقع برداشتن خطای زمان اجرا (Runtime Error) می‌گیری؛ اما با `#(<dut>_transaction)` کامپایلر تضمین می‌کنه فقط بسته‌های تراکنشِ خودت وارد این لوله می‌شن. (دقیقاً همون کاری که توی `tb_genetic_algorithm-(2).sv` خطوط ۱۹۱ و ۲۷۹ انجام شده).

---

#### ۲. کالبدشکافی `Generator` (تولیدکننده‌ی سناریوها)
وظیفه‌ی Generator فقط یک چیزه: **ساختن بسته‌های Transaction، رندوم کردن اون‌ها (یا تنظیم مستقیم برای Corner Caseها) و انداختنشون داخل Mailbox.**
* **قانون اول:** Generator هیچ دسترسی‌ای به `interface` یا کلاک نداره!
* **قانون دوم (دام مرگبار اشاره‌گرها و فلسفه‌ی `copy()`):**
  فرض کن توی Generator یه متغیر `tr = new();` ساختی و می‌ذاریش توی یه حلقه‌ی `repeat(20)`:
  * **اشتباه رایج:** در هر بار چرخش حلقه، `tr.randomize()` رو صدا بزنی و مستقیم بنویسی `mbx.put(tr);`.
  * **فاجعه‌ای که رخ می‌ده:** چون حلقه زمان‌بر نیست (در زمان `0ns` شبیه‌سازی کل ۲۰ دور حلقه اجرا می‌شه)، هر ۲۰ بار، **آدرسِ یک خانه‌ی حافظه (Handle)** رو می‌ندازی توی میل‌باکس و هر بار مقادیر همون خانه رو بازنویسی (Overwrite) می‌کنی! وقتی Driver در سیکل‌های بعدی می‌ره سراغ میل‌باکس، می‌بینه هر ۲۰ تا بسته دقیقاً یکسانن و برابر با آخرین رندومِ حلقه هستن!
  * **راه‌حل استاندارد:** یا در هر دور حلقه `tr = new();` بزنی، یا (روش استانداردتر در صنعت و UVM) یک بار `Blueprint` بسازی، رندومش کنی، و بعد با متد Deep Copy بنویسی: `mbx.put(tr.copy());`.

---

#### ۳. کالبدشکافی `Driver` (مترجم بسته‌ها به پالس‌های الکتریکی / BFM)
به Driver در صنعت **BFM (Bus Functional Model)** هم می‌گن. وظیفه‌ش اینه که از یک طرف بسته‌ی سطح بالا رو از `mailbox` بگیره و از طرف دیگه، طبق پروتکلِ سخت‌افزار، پین‌های `interface` رو با کلاک جلو ببره.

چهار رکن اساسی که **حتماً** باید توی هر Driver استانداردی رعایت کنی:

1. **پل ارتباطی (`virtual interface`):**
   کلاس یه موجودیت پویا (Dynamic) در حافظه‌ی RAM هست، ولی `interface` یه ماژول ایستا (Static) در سخت‌افزاره. برای اینکه کلاس بتونه پین‌های اینترفیس رو تکون بده، باید یه اشاره‌گر بهش داشته باشه که بهش می‌گیم `virtual interface`. و برای امنیت کامل، دقیقاً به Modport مربوط به درایور وصلش می‌کنیم:
   ```systemverilog
   virtual <dut>_if.DRV vif;
   ```
2. **وظیفه‌ی اول: `reset_dut()` استاندارد:**
   قبل از ارسال هر تراکنشی، Driver باید مدار رو به حالت اولیه‌ی امن ببره. یعنی تمام ورودی‌ها (`start`، `in_data` و ...) رو صفر کنه، `rst_n` رو فعال کنه، چند کلاک (`RESET_CYCLES`) صبر کنه و بعد ریست رو آزاد کنه. (مثل خطوط ۲۸۸ تا ۳۰۱ در `tb_genetic_algorithm-(2).sv`).
3. **وظیفه‌ی دوم: مدیریت Handshake و Idle Cycles:**
   وقتی درایور بسته رو با `mbx.get(tr)` گرفت:
   * اول به اندازه‌ی `tr.start_delay` کلاک صبر می‌کنه (اینطوری هم حالت Back-to-Back وقتی `delay == 0` هست تست می‌شه، هم حالت استراحت بین پکت‌ها).
   * بعد در لبه‌ی کلاک (`@(vif.drv_cb)`)، دیتا رو می‌ذاره روی باس و `start <= 1'b1` می‌کنه.
   * در کلاک بعدی، بلافاصله `start <= 1'b0` رو پایین می‌آره تا DUT دوباره استارت نخوره!
4. **وظیفه‌ی سوم: جلوگیری از بن‌بست (Deadlock-Free Wait) برای DUTهای چندسیکلی:**
   اگر DUT تک‌سیکلیه، همون کلاک بعدی کار تمومه. اما اگر مثل الگوریتم ژنتیک (`tb_genetic_algorithm-(2).sv` خط ۳۱۸) چندسیکلیه، درایور نباید بسته‌ی بعدی رو بفرسته تا وقتی که `done` یک بشه:
   ```systemverilog
   do begin
       @(vif.drv_cb);
   end while (vif.drv_cb.done !== 1'b1);
   ```
   *(استفاده از `!==` به جای `!=` باعث می‌شه اگر `done` مقدار `X` یا `Z` هم بود، حلقه به اشتباه شکسته نشه).*

---

### بخش دوم: کد آماده برای ریپوی یادداشت‌هایت (قابل الحاق مستقیم به `<dut>_tb_pkg.sv`)

حالا چطور این‌ها رو توی ریپوی گیت یا یادداشت‌هات سازماندهی کنی؟
بهترین ساختار برای ریپوی `SV-Verification-Templates` اینه که کلاس‌های `Generator` و `Driver` رو **مستقیماً داخل همون فایل `<dut>_tb_pkg.sv`** (بلافاصله بعد از کلاس `Transaction` که در پله ۴ نوشتی و قبل از `endpackage`) قرار بدی. چرا؟ چون در معماری استاندارد، تمام کلاس‌های تست‌بنچ داخل پکیج کامپایل می‌شن و فایل `tb_top.sv` فقط با یک خط `import <dut>_tb_pkg::*;` همه‌شون رو صدا می‌زنه.

اول اون دو تا ایراد کوچیکِ پله ۱ و ۴ (تعریف `op_mode_e` و اصلاح بازه‌ی Constraint برای Vivado XSim) رو توی کدت فیکس کن، و بعد این بلوک **STEP 5** رو که دقیقاً با استایل کامنت‌گذاریِ خودت نوشتم، بذار زیر خط ۱۱۸ فایل `<dut>_tb_pkg.sv`:

```systemverilog
    //=============================================================================
    // QUICK FIX FOR STEP 1 & STEP 4 (Update these lines in your existing pkg):
    // 1. In Step 1.4, add 'op_mode_e' or use 'scenario_e' consistently:
    //    typedef enum logic [1:0] { OP_ADD = 2'b00, OP_SUB = 2'b01, OP_AND = 2'b10, OP_OR = 2'b11 } op_mode_e;
    // 2. In Step 4.3 (line 82), replace [1 : ('1 - 1)] with XSim-safe syntax:
    //    [data_t'(1) : data_t'('1) - 1'b1] :/ 70
    //=============================================================================


    //-----------------------------------------------------------------------------
    // STEP 5: Stimulus Generation & Pin Driving (Generator & Driver Classes)
    //-----------------------------------------------------------------------------
    
    //=========================================================================
    // 5.1 Generator Class (The Producer)
    //=========================================================================
    // Note 1 (Separation of Concerns):
    // The Generator operates purely at the transaction level. It has NO access 
    // to the virtual interface or clock, meaning you can change the physical pin 
    // protocol without ever touching the stimulus generation logic.
    class <dut>_generator;

        // Parameterized Mailbox for type-safe communication with the Driver
        mailbox #(<dut>_transaction) gen2drv_mbx;
        
        // Total number of transactions to generate
        int num_transactions;

        // Blueprint object handle
        <dut>_transaction blueprint_tr;

        // Constructor: Connects the shared mailbox handle from the Environment
        function new(mailbox #(<dut>_transaction) gen2drv_mbx, int num_transactions = NUM_RANDOM_RUNS);
            this.gen2drv_mbx      = gen2drv_mbx;
            this.num_transactions = num_transactions;
            this.blueprint_tr     = new();
        endfunction : new

        // Helper Task: Randomize with inline constraints, clone, and send
        // Note 2 (Why clone via copy()?):
        // Calling gen2drv_mbx.put(blueprint_tr) directly would pass the SAME memory 
        // handle every time, overwriting previous transactions in the FIFO queue!
        task send_Corner_or_Rand(scenario_e scen);
            case (scen)
                SCEN_CORNER_ZERO: begin
                    if (!blueprint_tr.randomize() with { in_data == '0; start_delay == 0; })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_ZERO!");
                end
                SCEN_CORNER_MAX: begin
                    if (!blueprint_tr.randomize() with { in_data == '1; start_delay == 0; })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_MAX!");
                end
                SCEN_CORNER_ALTERNATE: begin
                    if (!blueprint_tr.randomize() with { in_data == DATA_WIDTH'(16'hAAAA); })
                        $fatal(1, "[GEN] Randomization failed for SCEN_CORNER_ALTERNATE!");
                end
                default: begin // SCEN_RANDOM (Uses default class constraints)
                    if (!blueprint_tr.randomize())
                        $fatal(1, "[GEN] Standard randomization failed!");
                end
            endcase

            // CRITICAL: Always put a deep copy into the mailbox!
            gen2drv_mbx.put(blueprint_tr.copy());
        endtask : send_Corner_or_Rand

        // Main Generator Execution Task
        task run();
            $display("[%0t] [GEN] Starting generation of %0d transactions...", $time, num_transactions);

            // Phase A: Deterministic Directed Corner Cases (Guaranteed hits early in sim)
            send_Corner_or_Rand(SCEN_CORNER_ZERO);
            send_Corner_or_Rand(SCEN_CORNER_MAX);
            send_Corner_or_Rand(SCEN_CORNER_ALTERNATE);

            // Phase B: Constrained-Random Stress Testing for the remaining runs
            for (int i = 3; i < num_transactions; i++) begin
                send_Corner_or_Rand(SCEN_RANDOM);
            end

            $display("[%0t] [GEN] All %0d transactions queued into Mailbox.", $time, num_transactions);
        endtask : run

    endclass : <dut>_generator


    //=========================================================================
    // 5.2 Driver Class / Bus Functional Model (The Consumer)
    //=========================================================================
    // Note 3 (Bridging Dynamic OOP to Static Hardware):
    // Classes are dynamic objects, while interfaces are static modules. The Driver 
    // uses a 'virtual interface' pointer restricted to the .DRV modport to drive 
    // physical pins safely via the clocking block (@vif.drv_cb).
    class <dut>_driver;

        // Virtual interface handle with DRV modport access control
        virtual <dut>_if.DRV vif;

        // Shared Mailbox handle to pull transactions from the Generator
        mailbox #(<dut>_transaction) gen2drv_mbx;

        // Constructor
        function new(virtual <dut>_if.DRV vif, mailbox #(<dut>_transaction) gen2drv_mbx);
            this.vif         = vif;
            this.gen2drv_mbx = gen2drv_mbx;
        endfunction : new

        //---------------------------------------------------------------------
        // Task 1: Standard Hardware Reset Sequence
        //---------------------------------------------------------------------
        // Initializes all TB-driven pins to known values ('0) to prevent X-propagation
        // into the DUT at time 0.
        task reset_dut();
            $display("[%0t] [DRV] Asserting Hardware Reset for %0d cycles...", $time, RESET_CYCLES);
            vif.drv_cb.rst_n   <= 1'b0;
            vif.drv_cb.start   <= 1'b0;
            vif.drv_cb.in_data <= '0;
            
            repeat (RESET_CYCLES) @(vif.drv_cb);
            
            vif.drv_cb.rst_n   <= 1'b1;
            @(vif.drv_cb); // Wait one stabilization cycle after reset release
            $display("[%0t] [DRV] Hardware Reset Released.", $time);
        endtask : reset_dut

        //---------------------------------------------------------------------
        // Task 2: Single Transaction Pin-Level Handshake
        //---------------------------------------------------------------------
        task drive_transaction(<dut>_transaction tr);
            // 1. Apply randomized idle cycles before starting (0 = back-to-back stress)
            repeat (tr.start_delay) @(vif.drv_cb);

            // 2. Drive payload and assert 'start' trigger synchronously
            @(vif.drv_cb);
            vif.drv_cb.in_data <= tr.in_data;
            vif.drv_cb.start   <= 1'b1;

            // 3. De-assert 'start' on the very next clock edge (Single-cycle pulse)
            @(vif.drv_cb);
            vif.drv_cb.start   <= 1'b0;

            // 4. Wait for DUT completion handshake:
            // - For Multi-Cycle DUTs: Wait in a loop until 'done' is strictly 1'b1.
            //   (Note: SVA timeout or Global Watchdog will catch hangs if 'done' never arrives).
            // - For Single-Cycle Combinational/Registered DUTs where 'done' pulses 
            //   immediately on the cycle after 'start', this check resolves immediately.
            while (vif.drv_cb.done !== 1'b1) begin
                @(vif.drv_cb);
            end
        endtask : drive_transaction

        //---------------------------------------------------------------------
        // Task 3: Main Driver Loop (Runs continuously in fork...join_none)
        //---------------------------------------------------------------------
        task run();
            <dut>_transaction tr;
            forever begin
                // Blocking call: Suspends Driver execution until a packet arrives in Mailbox
                gen2drv_mbx.get(tr);
                
                // Drive the packet onto the physical interface
                drive_transaction(tr);
            end
        endtask : run

    endclass : <dut>_driver
```

---

### بخش سوم: چطور این یادداشت‌ها رو توی ریپوی گیت‌هاب/تقلب‌نامه‌ات (Cheat-Sheet Repo) ساختار بدی؟

برای اینکه این چیزهایی که یاد می‌گیری تبدیل به یه مرجع سریع و دائمی برات بشه (چه برای پروژه‌های دانشگاه/ارشد و چه برای مرور شبِ مصاحبه)، پیشنهاد می‌کنم توی ریپویت این ساختار پوشه و جدولِ چک‌لیست رو توی فایل `README.md` بسازی:

#### ۱. ساختار پیشنهادی پوشه‌ها در ریپو:
```text
sv-verification-templates/
├── README.md                  <-- خلاصه معماری، قوانین طلایی و چک‌لیست دیباگ (تقلب‌نامه اصلی)
├── templates/                 <-- قالب‌های خام آماده کپی برای پروژه‌های جدید
│   ├── 01_<dut>_tb_pkg.sv     <-- شامل Step 1 (Params/Types), Step 4 (Transaction), Step 5 (Gen/Drv), Step 6 (Mon/Scb)
│   ├── 02_<dut>_if.sv         <-- شامل Step 2 (Clocking/Modports) و Step 3 (SVA Protocol Checks)
│   └── 03_tb_<dut>_top.sv     <-- شامل Step 7 (DUT Instantiation, Coverage, Watchdog, Env Run)
└── examples/                  <-- مثال‌های واقعی کامپایل‌شده و آماده اجرا در Vivado
    ├── simple_calc/           <-- مثال آموزشی تک‌سیکلی
    └── genetic_algorithm/     <-- مثال پیشرفته چندسیکلی (همین فایل tb_genetic_algorithm.sv)
```

#### ۲. قالب یادداشت Markdown برای بخش Step 5 (مناسب کپی در `README.md` یا Obsidian/Notion):

```markdown
## Step 5: Generator & Driver (Producer-Consumer Pattern)

### 1. Core Architecture Rules
* **Generator (Producer):** Purely transaction-level. **NEVER** put `@(posedge clk)` or `vif` inside the Generator.
* **Mailbox (Channel):** Always parameterize (`mailbox #(tr_class) mbx = new();`) to enforce compile-time type checking.
* **Driver (Consumer / BFM):** Only talks to `virtual <dut>_if.DRV vif` via clocking block `@(vif.drv_cb)` using non-blocking assignments (`<=`).

### 2. The 3 Deadly Bugs & How This Template Prevents Them
| Bug / Symptom | Root Cause | Template Fix |
| :--- | :--- | :--- |
| **All driven packets have identical data!** | Generator called `mbx.put(tr)` in a loop without cloning; overwrote the same object handle in memory. | Always call **`mbx.put(tr.copy())`** after `randomize()`. |
| **Infinite loop / Simulation hangs at time 0** | Driver used `forever` loop without blocking `mbx.get(tr)` or `@(vif.drv_cb)`. | `mbx.get(tr)` blocks until data exists; `drive_transaction` advances time via `@(vif.drv_cb)`. |
| **Vivado XSim Error on `virtual interface` inside `new()`** | Passing structural interface instance (`intf`) directly into class constructor in `tb_top`. | Declare explicit `virtual <dut>_if vif_inst = intf;` in `tb_top` and pass `vif_inst` to `new()`. |

### 3. Inline Constraint Syntax Quick-Ref
When mixing directed corner cases with random fields inside the Generator:
```systemverilog
if (!blueprint_tr.randomize() with { in_data == '0; start_delay == 0; })
    $fatal(1, "Randomization failed!");
```
* Always check the return value of `randomize()` with `if (!...)` so contradictory constraints fail immediately instead of silently driving unrandomized zeros.

---

اگر سوالی روی نحوه‌ی کارکرد `gen2drv_mbx.get(tr)`، نحوه‌ی نوشتن `randomize() with {...}` در Generator، یا حلقه انتظار `while (vif.drv_cb.done !== 1'b1)` در Driver داری بپرس؛ وگرنه هر وقت این بخش رو به `<dut>_tb_pkg.sv` اضافه کردی، بگو تا بریم سراغ جذاب‌ترین بخش تست‌بنچ یعنی **پله ۶: Monitor، Scoreboard (مدل مرجع طلایی) و Functional Coverage**!
