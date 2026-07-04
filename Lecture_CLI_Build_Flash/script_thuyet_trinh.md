# Script thuyết trình — Buổi 03: Build & Flash Firmware qua CLI

Board: **STM32 Blue Pill (STM32F103C8T6)** | Dự án thực hành: **i2c_demo_baremetal**
Slide đi kèm: `main.pdf` (51 trang, biên dịch từ `main.tex`)

Cách dùng file này: mỗi mục ứng với **đúng một slide**, theo thứ tự xuất hiện trong `main.pdf` (51 trang). Phần lớn nội dung kỹ thuật đã nằm trên slide — lời thoại dưới đây là phần **giải thích, dẫn dắt và đặt câu hỏi** để lớp bám theo, không phải đọc lại chữ trên slide. Riêng 2 mục ngay trước SLIDE 5 (kiểm tra môi trường, check-in build) **không có slide riêng** trong `main.pdf` — phần cài đặt chi tiết bị loại khỏi bản deck dạy trực tiếp (`\iffalse...\fi` trong `main.tex`, vì sinh viên tự cài ở nhà); giảng viên nói bằng lời trước khi chuyển sang Phần 1.

**Bố cục buổi học:** 5 phần chính + 2 lần giải lao ngắn.
1. Định hướng & kiểm tra môi trường
2. Luồng biên dịch: từ `.c` tới `.bin`
3. Bộ nhớ MCU & Linker script
4. CMake — mô tả dự án một lần
5. Ninja & tự động hóa bằng script
6. Nạp firmware qua SWD & CLI → Tổng kết & hướng tới CI/CD

---

## SLIDE 1 — Trang bìa

> Chào cả lớp. Buổi hôm nay có tên "Build và Flash Firmware qua Command Line" — nói cách khác, hôm nay chúng ta sẽ **rời khỏi các IDE bấm-nút-là-chạy** như Keil hay STM32CubeIDE, để tự tay điều khiển từng bước: từ lúc gõ code cho đến lúc con chip trên board Blue Pill chạy đúng chương trình mình viết.
>
> Toàn bộ ví dụ hôm nay lấy từ một dự án thực hành thật tên là `i2c_demo_baremetal` — chương trình đọc cảm biến nhiệt độ/độ ẩm AHT20 qua I2C rồi log ra UART. Bạn nào đã build thử ở nhà theo hướng dẫn thì lát nữa sẽ thấy quen ngay.

---

## SLIDE 2 — Nội dung buổi học

> Buổi học gồm 5 phần chính và 2 lần giải lao ngắn. Chúng ta sẽ đi theo đúng trình tự mà một firmware thật sự trải qua: từ **hiểu luồng biên dịch**, tới **bộ nhớ và linker script**, tới **dùng CMake và Ninja để build**, rồi **đóng gói thành script tự động**, và cuối cùng là **nạp xuống phần cứng thật qua dòng lệnh**.
>
> Cách tiếp cận của buổi học: với mỗi công cụ, mình tập trung giải thích **nó là gì** và **vì sao mình cần nó**. Còn phần gõ lệnh cụ thể, các bạn sẽ **tự thực hành** ngay tại lớp — mình hướng dẫn cú pháp và giải thích ý nghĩa từng tham số.

---

## SLIDE 3 — Vì sao rời khỏi IDE đóng gói sẵn?

> Mình đặt câu hỏi trước: khi các bạn bấm nút Build trong Keil hoặc CubeIDE, bên trong nó thực sự chạy lệnh gì? ... Đa số sẽ không biết chính xác — và đó chính là điểm hạn chế. IDE che giấu toàn bộ toolchain, mỗi IDE lại cấu hình theo cách riêng, nên rất khó tái lập trên máy khác hay ghép vào một hệ thống tự động.
>
> Ví dụ cụ thể: nếu công ty muốn mỗi lần có người đẩy code lên GitHub thì một **máy chủ tự động build và kiểm tra firmware** — máy chủ đó không có màn hình, không có chuột để bấm nút. Nó chỉ chạy được **lệnh dòng lệnh (CLI)**. Đây chính là lý do ngành nhúng luôn đòi hỏi kỹ sư biết build bằng CLI, không chỉ biết bấm nút.
>
> IDE không hề sai — nó nhanh và tiện. Vấn đề chỉ là nó *giấu* toolchain đi. Khi bạn tự gõ được từng lệnh, bạn có thể tái lập chính xác quy trình đó ở bất cứ đâu: máy đồng nghiệp, container Docker, hay một build server. Đó là ba mục tiêu của buổi hôm nay, như trên slide.

---

## SLIDE 4 — Bức tranh toàn cảnh: 3 câu hỏi

> Trước khi đi vào chi tiết, mình cho các bạn thấy bản đồ của cả buổi học, gói trong ba câu hỏi.
>
> Khối một — **Code thành Firmware**: trình biên dịch và linker biến file `.c` thành file `.bin` như thế nào? Đây là Phần 2 và 3.
> Khối hai — **Tổ chức và lặp lại**: CMake, Ninja, script giúp build ổn định, nhanh và tự động ra sao? Đây là Phần 4.
> Khối ba — **Firmware thành Chip**: SWD và `STM32_Programmer_CLI` ghi file `.bin` vào flash của MCU thế nào? Đây là Phần 5.
>
> Ba khối này ghép lại thành **một dòng chảy duy nhất**: sửa code, rồi board chạy chương trình mới. Các bạn cứ giữ sơ đồ này trong đầu, mỗi phần sau là một mảnh của bức tranh này.

---

## (Không có slide riêng — GV nói bằng lời trước khi qua Phần 1) — Kiểm tra môi trường: bốn công cụ, bốn vai trò

> Trước buổi học, các bạn đã được yêu cầu cài sẵn bốn công cụ. Mình dành ít phút để **xác nhận mọi người cài đúng**, vì nếu phần này hỏng thì các phần thực hành sau không làm được.
>
> Gõ lần lượt bốn lệnh kiểm tra phiên bản trên slide. Nếu lệnh nào báo "command not found" nghĩa là công cụ đó chưa nằm trong biến môi trường `PATH`.
>
> Mỗi công cụ một vai trò rõ ràng, như bảng bên dưới: `arm-none-eabi-gcc` dịch code thành mã máy Cortex-M3; `cmake` sinh ra file cấu hình build; `ninja` chạy các lệnh biên dịch; `STM32_Programmer_CLI` ghi firmware xuống chip. Cả buổi hôm nay xoay quanh đúng bốn công cụ này.
>
> *(Đi vòng quanh lớp hoặc màn hình chia sẻ, xử lý các bạn bị lỗi PATH hoặc thiếu compiler.)*

---

## (Không có slide riêng — GV nói bằng lời trước khi qua Phần 1) — Check-in: build thử dự án mẫu

> Bây giờ mọi người mở dự án `i2c_demo_baremetal` và chạy hai lệnh trên slide: `cmake -B build -G Ninja` để cấu hình, rồi `cmake --build build` để biên dịch. Đây chính là hai lệnh mình sẽ mổ xẻ kỹ ở Phần 4 — bây giờ cứ chạy trước, hiểu sau.
>
> Tiêu chí thành công: trong thư mục `build/` xuất hiện ba file cùng tên với đuôi `.elf`, `.hex`, `.bin`, và ở cuối có in ra dòng phần trăm bộ nhớ đã dùng. Bạn nào thấy đủ thì giơ tay.
>
> Một ghi chú: ba file `.elf/.hex/.bin` này do lệnh `objcopy` trong `CMakeLists.txt` tự sinh ra — chúng ta sẽ xem chính xác nó hoạt động thế nào ở Phần 4. Bạn nào bị lỗi thì giơ tay, ta cùng đọc thông báo lỗi ngay bây giờ.

---

## SLIDE 5 — Divider "PHẦN 1: Luồng biên dịch"

> Sang Phần 1. Mình trả lời câu hỏi: khi bấm build, máy tính thực sự làm những bước nào để biến file `.c` thành file `.bin`?

---

## SLIDE 6 — Bốn giai đoạn ẩn sau một lệnh gcc

> Một lệnh `gcc` trông như một bước, nhưng thực ra ẩn bên trong là **bốn giai đoạn** nối tiếp nhau, như sơ đồ.
>
> **Preprocess** — xử lý `#include`, `#define`, `#ifdef`: dán nội dung header vào, thay macro bằng giá trị. Kết quả là một file C "phẳng".
> **Compile** — dịch code C sang **assembly** của kiến trúc đích, tức Cortex-M3.
> **Assemble** — dịch assembly sang **mã máy**, đóng gói thành **object file** `.o`.
> **Link** — ghép mọi `.o` với thư viện, gán địa chỉ theo linker script, cho ra `.elf` hoàn chỉnh.
>
> Trong thực tế, một lệnh `gcc` thường làm cả bốn bước một lúc. Nhưng hiểu tách bạch giúp bạn làm được một việc rất quan trọng: **đọc đúng tầng đang gây lỗi**. Bốn slide tiếp theo đi qua từng giai đoạn.

---

## SLIDE 7 — Giai đoạn 1: Bộ tiền xử lý (Preprocessor)

> Giai đoạn đầu tiên. Nhìn đoạn code thật từ `main.c`: hằng số `AHT20_ADDRESS` được khai báo bằng `#define` là `0x38`. Preprocessor sẽ thay **mọi** chỗ viết `AHT20_ADDRESS` bằng đúng giá trị `0x38` **trước khi** compiler nhìn thấy code.
>
> Ngoài thay macro, preprocessor còn dán toàn bộ header `#include` vào file, và chọn nhánh `#ifdef` — ví dụ chỉ giữ code debug khi macro `DEBUG` được định nghĩa.
>
> Vì sao cần biết tầng này? Vì một lỗi kiểu "macro chưa khai báo" hay macro bị sai giá trị là vấn đề ở **tầng preprocess**, không phải logic chương trình. Bạn có thể xem file sau khi đã bung bằng cờ `arm-none-eabi-gcc -E`.

---

## SLIDE 8 — Giai đoạn 2: Compile — nơi cảnh báo xuất hiện

> Giai đoạn compile là nơi compiler kiểm tra code và sinh cảnh báo. Dự án của chúng ta bật cảnh báo khá nghiêm ngặt: `-Wall -Wextra -Wpedantic` — gần như mọi cảnh báo hữu ích đều được bật.
>
> Phân biệt hai loại thông báo: `error` thì build **dừng**, bắt buộc phải sửa — ví dụ thiếu dấu chấm phẩy, sai kiểu dữ liệu. Còn `warning` thì build vẫn chạy, nhưng đó là **mùi lỗi** — biến khai báo mà không dùng, so sánh sai dấu... nên tập thói quen build sạch cảnh báo.
>
> Slide cũng cho thấy hai chế độ tối ưu: `-O0 -g3` cho bản Debug — không tối ưu, giữ đầy đủ thông tin để debug từng dòng; còn `-Os` cho bản Release — nén chặt code để vừa 64KB flash của Blue Pill. Cờ `-ffunction-sections -fdata-sections` ở dưới đặt mỗi hàm và biến vào một section riêng — đây là bước chuẩn bị để linker loại bỏ code chết ở giai đoạn 4.

---

## SLIDE 9 — Giai đoạn 3: Object file `.o` chứa gì bên trong?

> Sau khi compile và assemble, mỗi file `.c` cho ra một object file `.o`. Bên trong nó chia thành nhiều **section**, như sơ đồ: `.text` là mã lệnh; `.rodata` là hằng số và chuỗi; `.data` là biến toàn cục có giá trị đầu; `.bss` là biến toàn cục bằng 0; và cuối cùng là bảng **symbol** kèm thông tin **relocation**.
>
> Điểm mấu chốt: mỗi file `.c` được dịch **độc lập**, nên tại thời điểm này nó **chưa biết địa chỉ tuyệt đối** của mình. Khi `main.c` gọi hàm `i2c_write` nằm ở file khác, compiler để lại một **ô trống** kèm ghi chú relocation — "chỗ này cần điền địa chỉ của `i2c_write`, sẽ giải quyết sau ở bước link".
>
> Bảng symbol liệt kê những gì file này **cung cấp** và những gì nó **cần**. Các bạn có thể quan sát bằng `arm-none-eabi-nm` để xem symbol, hoặc `objdump -h` để xem danh sách section.

---

## SLIDE 10 — Giai đoạn 4: Linker — ghép mảnh & gán địa chỉ

> Giai đoạn cuối và quan trọng nhất về mặt khái niệm: linker. Nó nhận tất cả các file `.o` — `main.o`, `i2c_handler.o`, `uart_handler.o` — cộng với linker script, và làm ba việc.
>
> **Symbol resolution**: nối lời gọi `i2c_write` trong `main.o` tới định nghĩa thật của nó trong `i2c_handler.o`.
> **Relocation**: điền địa chỉ tuyệt đối vào các ô trống mà giai đoạn 3 để lại, dựa trên bản đồ bộ nhớ do linker script quy định.
> **Garbage collection**: với cờ `-Wl,--gc-sections`, hàm nào không ai gọi sẽ bị **loại khỏi** file `.elf` — đây là lý do việc tách section ở giai đoạn 2 lại quan trọng: nó cho phép firmware gọn hơn.

---

## SLIDE 11 — Lỗi linker kinh điển: undefined reference

> Đây là lỗi các bạn chắc chắn sẽ gặp, nên mình dừng lại. Giả sử ta quên khai báo `uart_handler.c` trong `CMakeLists.txt`, linker sẽ báo: `undefined reference to 'uart_log'`.
>
> Đọc lỗi này thế nào? Giai đoạn **compile đã xong** — mỗi file `.o` tự dịch được bình thường. Lỗi nằm ở **linker**: có lời gọi hàm `uart_log`, nhưng **không file `.o` nào cung cấp** định nghĩa cho nó, vì file chứa định nghĩa đã bị bỏ sót.
>
> Cách sửa: thêm file nguồn còn thiếu vào `target_sources`, hoặc link đúng thư viện, rồi cấu hình lại.
>
> Quy tắc để nhớ: `undefined reference` nghĩa là **thiếu file hoặc thư viện** — tầng link. Còn `expected ';'` nghĩa là **sai cú pháp** — tầng compile. Nhìn thông báo là biết ngay đi tìm ở đâu.

---

## SLIDE 12 — Ba đầu ra: `.elf` — `.hex` — `.bin`

> Ở bước link ta có `.elf`, rồi từ đó sinh ra `.hex` và `.bin`. Ba định dạng, ba vai trò, như bảng.
>
> `.elf` là bản **đầy đủ nhất** — có mã máy, có section, và quan trọng là có **symbol và thông tin debug**. Dùng để debug bằng GDB, phân tích, đo kích thước.
> `.hex` là định dạng Intel HEX — chứa dữ liệu **kèm địa chỉ**, ở dạng văn bản, nạp được bằng nhiều công cụ.
> `.bin` là **chỉ** byte nhị phân thuần, **không mang địa chỉ**.
>
> Vì sao có nhiều định dạng? Vì `.elf` có nhiều thông tin thừa với chip. `.bin` và `.hex` là bản rút gọn, chỉ chứa đúng thứ sẽ được ghi vào flash. Nhớ điểm này: vì `.bin` không mang địa chỉ, khi nạp ta **bắt buộc phải chỉ rõ** địa chỉ `0x08000000` cho công cụ — chuyện này quay lại ở Phần 5.

---

## SLIDE 13 — `.hex`/`.bin` sinh ra từ đâu? — objcopy

> Vậy ai tạo ra `.hex` và `.bin`? Chính là công cụ `objcopy`. Trong `CMakeLists.txt`, sau khi có `.elf`, hai lệnh `objcopy` tự chạy: một lệnh trích ra Intel HEX, một lệnh trích ra binary thuần. Kèm theo là `arm-none-eabi-size` in ra kích thước.
>
> Điều đang xảy ra: `objcopy` "lột" phần debug và symbol ra khỏi `.elf`, chỉ giữ lại dữ liệu sẽ nằm trên chip. Nhờ được gắn vào CMake, mỗi lần build là có ngay đủ ba file mà **không cần gõ tay** — đây chính là lý do lúc check-in đầu giờ, chỉ một lệnh mà các bạn có đủ ba đầu ra.

---

## SLIDE 14 — Hoạt động: soi kích thước firmware thật

> Bây giờ thực hành quan sát. Mọi người mở thư mục `build/` và chạy `arm-none-eabi-size` lên file `.elf`. Lệnh này in ba cột: `text` là mã lệnh cộng hằng số nằm trong FLASH; `data` là biến đã khởi tạo; `bss` là biến bằng 0 nằm trong RAM.
>
> Bốn câu hỏi thảo luận trên slide, mọi người tự làm vài phút rồi mình gọi trả lời:
> 1. Cột `text` hay `data` lớn hơn? Vì sao `text` chiếm FLASH?
> 2. `text + data` chiếm bao nhiêu trong 64KB FLASH? Còn dư bao nhiêu?
> 3. `data + bss` chiếm bao nhiêu trong 20KB RAM?
> 4. Mở file `.map`, tìm dòng chứa `Reset_Handler` — nó nằm ở địa chỉ nào?
>
> *(Đi vòng hỗ trợ, sau đó gọi 2–3 bạn chia sẻ kết quả. Con số RAM/FLASH ở đây sẽ được nối lại với linker script ở Phần 2.)*

---

## SLIDE 15 — Giải lao

> Mọi người nghỉ ngắn, quay lại đúng giờ để mình bắt đầu phần bộ nhớ và linker script.

---

## SLIDE 16 — Divider "PHẦN 2: Bộ nhớ MCU & Linker script"

> Phần 2 trả lời câu hỏi vật lý: cái firmware ta vừa build nằm ở đâu trên con chip, và ai quyết định điều đó?

---

## SLIDE 17 — Bản đồ bộ nhớ STM32F103C8T6

> Chip trên Blue Pill có hai vùng nhớ chính, như sơ đồ. **FLASH**: 64KB, bắt đầu từ `0x08000000`, quyền đọc và thực thi — giữ chương trình ngay cả khi mất điện, nên đây là nơi firmware "định cư". **RAM**: 20KB, bắt đầu từ `0x20000000`, đọc-ghi được nhưng mất khi tắt nguồn — nơi biến làm việc và ngăn xếp sống lúc chạy.
>
> Hai con số địa chỉ này **không phải quy ước ngẫu nhiên** — chúng do kiến trúc chip quy định, và được ghi thẳng trong file `STM32F103XX_FLASH.ld` của dự án. Slide tiếp theo mình mở đúng file đó ra đọc.

---

## SLIDE 18 — Linker script (1): khối MEMORY

> Đây là đoạn trích nguyên văn từ `STM32F103XX_FLASH.ld`. Khối `MEMORY` khai báo cho linker biết **có những vùng nhớ nào**: mỗi vùng có tên, địa chỉ bắt đầu `ORIGIN`, độ dài `LENGTH`, và quyền truy cập — `r` đọc, `w` ghi, `x` thực thi.
>
> Dòng `_estack = ORIGIN(RAM) + LENGTH(RAM)` đặt đỉnh ngăn xếp ở **cuối RAM**. Stack trên Cortex-M lớn dần **đi xuống**, nên bắt đầu từ đỉnh này.
>
> Một lợi ích quan trọng: nếu code hoặc data vượt quá `LENGTH`, linker sẽ báo lỗi `region overflowed` **ngay lúc build** — an toàn hơn nhiều so với việc tràn bộ nhớ âm thầm rồi chip chạy sai lúc đã nạp xuống board.

---

## SLIDE 19 — Linker script (2): sắp xếp section vào FLASH

> Sau khối `MEMORY` là khối `SECTIONS` — nó quyết định **section nào đặt vào vùng nào**. Chú ý toán tử `>FLASH` ở cuối mỗi dòng: nó bảo linker "đặt section này vào vùng FLASH".
>
> Thứ tự ở đây rất quan trọng. Section `.isr_vector` — bảng vector ngắt — **bắt buộc** nằm ngay đầu, tại `0x08000000`, vì khi reset CPU tìm bảng vector đúng ở địa chỉ đó. Từ khóa `KEEP(...)` bao quanh nó để chặn cơ chế `--gc-sections` xóa nhầm — vì xét về mặt "có ai gọi không" thì bảng vector trông như không ai gọi, nhưng phần cứng cần nó.
>
> Sau bảng vector là `.text` và `.rodata` — mã lệnh và hằng số — cũng nằm trong FLASH.

---

## SLIDE 20 — Linker script (3): `.data` — nghịch lý "ở hai nơi"

> Đây là phần tinh tế nhất, các bạn nghe kỹ. Xét một biến toàn cục có giá trị đầu, ví dụ `int x = 5;`. Nó gặp một mâu thuẫn: giá trị `5` phải được **lưu bền** để không mất khi tắt nguồn, tức phải nằm trong **FLASH**; nhưng biến lại phải **ghi được** lúc chạy, tức phải sống trong **RAM**.
>
> Giải pháp của linker: section `.data` có **hai địa chỉ**. Địa chỉ tải — gọi là LMA, khai báo bằng `AT> FLASH` — nằm trong FLASH, giữ giá trị khởi tạo. Địa chỉ chạy — gọi là VMA, khai báo bằng `>RAM` — nằm trong RAM. Dòng `_sidata = LOADADDR(.data)` ghi lại chính địa chỉ tải trong FLASH đó.
>
> Vậy ai chép từ FLASH sang RAM? Chính là `Reset_Handler` trong file startup: nó copy khối `.data` từ `_sidata` bên FLASH sang vùng `_sdata..._edata` bên RAM, **trước khi** vào `main()`. Hai khái niệm LMA và VMA này là chìa khóa để hiểu trình tự startup ở slide sau.

---

## SLIDE 21 — Linker script (4): `.bss`, heap & stack

> Tiếp theo là `.bss` — chứa biến toàn cục **không** khởi tạo, ví dụ `static int c;`. Điểm hay: biến loại này **không tốn một byte FLASH nào** — linker chỉ cần biết "cần bao nhiêu RAM", còn giá trị 0 thì startup sẽ dùng lệnh kiểu `memset` đặt về 0 lúc khởi động.
>
> Cuối cùng là vùng `._user_heap_stack`: hai dòng `. = . + 0x200` và `. = . + 0x400` "giữ chỗ" tối thiểu cho heap và stack. Nếu tổng mọi thứ vượt quá 20KB RAM, linker báo lỗi **ngay lúc link**, chứ không để chương trình chạy rồi mới sập.
>
> Nhờ tính toán trước ở tầng link, ta biết firmware có "vừa RAM" hay không **trước khi** nạp xuống board — đây là một khác biệt lớn giữa lập trình nhúng và lập trình trên PC.

---

## SLIDE 22 — Khi bấm reset, chuyện gì xảy ra?

> Bây giờ ghép mọi thứ lại thành một trình tự. Khi bấm reset, năm bước xảy ra, như sơ đồ.
>
> Một: CPU đọc 4 byte đầu tại `0x08000000` và nạp vào thanh ghi stack pointer.
> Hai: đọc 4 byte tiếp theo tại `0x08000004` — đó là địa chỉ `Reset_Handler` — rồi nhảy tới đó.
> Ba: `Reset_Handler` chép `.data` từ FLASH sang RAM và xóa `.bss` về 0 — đúng như đã nói ở hai slide trước.
> Bốn: gọi `SystemInit()` trong `system_stm32f1xx.c`, cấu hình PLL đưa clock lên 72MHz.
> Năm: gọi `main()`.
>
> Điểm cần nhớ: hai từ đầu của bảng vector chính là **giá trị stack pointer** và **địa chỉ Reset_Handler**. Và vì `.data`, `.bss` được dựng xong trước khi vào `main`, nên biến toàn cục đã có giá trị đúng ngay từ dòng đầu tiên của `main()` — đó không phải phép màu, mà là công của startup.

---

## SLIDE 23 — Vì sao lập trình viên nhúng phải hiểu linker script?

> Chốt lại Phần 2 bằng câu hỏi thực dụng: hiểu linker script để làm gì?
>
> Để **đọc và sửa được**: chuyển sang chip có 128KB flash thì chỉ đổi `LENGTH`; đặt một bootloader ở đầu flash thì dời `ORIGIN` của ứng dụng; muốn một hàm chạy trong RAM cho nhanh thì dùng section `.RamFunc`.
>
> Để **gỡ lỗi vùng nhớ**: gặp `region FLASH overflowed` là biết firmware quá to; chương trình chạy sai sau khi thêm một mảng lớn thì rất có thể là **tràn stack** đè lên vùng `.bss`.
>
> Yên tâm, buổi hôm nay chỉ cần **đọc hiểu vai trò** từng phần. Việc tự viết một linker script từ đầu sẽ để dành cho chủ đề bootloader về sau.

---

## SLIDE 24 — Divider "PHẦN 3: CMake"

> Sang Phần 3. Từ đây chuyển từ "hiểu chuyện gì xảy ra" sang "dùng công cụ để quản lý cả một dự án nhiều file". Bắt đầu với CMake.

---

## SLIDE 25 — CMake là gì — và không là gì?

> Lưu ý quan trọng nhất về CMake: nó **không phải** trình biên dịch, và cũng **không** trực tiếp build. CMake là **bộ sinh cấu hình**: đọc file mô tả `CMakeLists.txt`, rồi tạo ra file cho công cụ build thật sự — ở đây là Ninja. Nhìn cột bên phải: `CMakeLists.txt` mô tả *cái gì* cần build, `cmake` sinh ra *cách* build là `build.ninja`, rồi `ninja` mới thật sự tạo ra `.elf`.
>
> Vì sao cần bước trung gian này? Vì nếu không có CMake, mỗi lần build bạn phải tự tay gõ hàng chục cờ cho `gcc` — đường dẫn include, cờ `-mcpu`, các macro `-D`, đường dẫn linker script... rất dễ gõ sai hoặc quên, và không chia sẻ được cho người khác. CMake gom tất cả vào **một file duy nhất**, dùng lại được, độc lập với IDE.

---

## SLIDE 26 — Đọc CMakeLists.txt (1): sản phẩm & nguồn

> Đây là đoạn trích thật từ `CMakeLists.txt` của dự án — chính file các bạn vừa chạy lúc check-in. Ba việc cốt lõi:
>
> `include("cmake/gcc-arm-none-eabi.cmake")` — nạp file toolchain để build cho ARM chứ không phải cho PC; mình xem kỹ file này ở slide sau.
> `add_executable(...)` — khai báo "sản phẩm" cần tạo.
> `target_sources(...)` — liệt kê mọi file nguồn: `main.c`, `i2c_handler.c`, `uart_handler.c`, file startup `.s`, và `system_stm32f1xx.c`.
>
> Nhấn mạnh: **quên một file ở dòng `target_sources` này** chính là nguyên nhân phổ biến của lỗi `undefined reference` mà ta đã gặp ở Phần 1. Đây là chỗ đầu tiên cần kiểm khi gặp lỗi link.

---

## SLIDE 27 — Đọc CMakeLists.txt (2): macro & include path

> Slide này về hai lệnh nữa. `target_compile_definitions` tương đương cờ `-D` trên dòng lệnh gcc: ở đây định nghĩa `STM32F103xB` để chọn đúng nhánh header cho chip, `HSI_VALUE` khai báo tần số dao động nội, và `USE_FULL_ASSERT`.
>
> Chú ý biểu thức `$<$<CONFIG:Debug>:DEBUG>` — gọi là generator expression, nghĩa là "chỉ thêm macro `DEBUG` khi cấu hình build là Debug". Một dòng khai báo, phục vụ cả hai kiểu build Debug và Release.
>
> Còn `target_include_directories` cho compiler biết tìm file `.h` ở thư mục nào — ở dự án này chỉ cần thư mục gốc.

---

## SLIDE 28 — Đọc CMakeLists.txt (3): việc sau khi build

> Slide này giải thích ba file `.hex/.bin` xuất hiện từ đâu. Khối `add_custom_command(... POST_BUILD ...)` gắn thêm việc chạy **sau khi** `.elf` được tạo: hai lệnh `objcopy` sinh `.hex` và `.bin`, và lệnh `size` in kích thước.
>
> Vì sao gắn vào CMake? Vì mỗi lần `.elf` được build lại, ba lệnh này **tự chạy** — đảm bảo `.hex/.bin` luôn mới nhất, đồng bộ với code. Ngoài ra khai báo `ADDITIONAL_CLEAN_FILES` liệt kê `.map/.hex/.bin` để lệnh `clean` dọn sạch, tránh tình huống nạp nhầm file cũ. Đây chính xác là lý do ở check-in đầu giờ, chỉ một lệnh build mà có ngay đủ ba đầu ra.

---

## SLIDE 29 — Toolchain file (1): cách CMake biết "build cho ARM"

> Bây giờ mở file toolchain `cmake/gcc-arm-none-eabi.cmake`. Nó trả lời câu hỏi: làm sao CMake biết mình build cho ARM chứ không phải cho Windows?
>
> Dòng `set(CMAKE_SYSTEM_NAME Generic)` báo cho CMake: đích là hệ **không có hệ điều hành** — baremetal — nên đừng tự thêm các thư viện của PC.
>
> Và mọi công cụ đều mang tiền tố `arm-none-eabi-`: `gcc`, `objcopy`, `size`... đều là phiên bản cho ARM, thay cho phiên bản của máy chủ. Đây là chỗ CMake học được "dùng bộ công cụ nào để build".

---

## SLIDE 30 — Toolchain file (2): các cờ quyết định firmware

> Vẫn file toolchain, nhưng đây là các cờ thật sự định hình firmware. Mình chia hai nhóm.
>
> Nhóm CPU và linker: `-mcpu=cortex-m3` — đúng lõi CPU của Blue Pill; sai cờ này thì sinh ra lệnh chip không hiểu. `-T "STM32F103XX_FLASH.ld"` — đây chính là chỗ linker script được nhúng vào mọi lần link, trả lời câu hỏi của Phần 2 "ai áp bản đồ bộ nhớ lên firmware".
>
> Nhóm tối ưu dung lượng: `--specs=nano.specs` dùng newlib-nano, bản thư viện C gọn; `-Wl,--gc-sections` cho linker xóa section không dùng; cả hai giúp firmware vừa 64KB. Còn `-Wl,--print-memory-usage` chính là dòng in phần trăm flash/RAM mà các bạn thấy ở cuối lần build.
>
> Điểm chốt: đổi sang chip khác, ví dụ STM32F4, thường **chỉ cần sửa một file này** — `CMakeLists.txt` chính và code ứng dụng không đổi.

---

## SLIDE 31 — Out-of-source build: vì sao mọi thứ nằm trong `build/`

> Một khái niệm nhỏ nhưng quan trọng: cờ `-B build` bảo CMake đặt **mọi file sinh ra** vào thư mục `build/`, tách khỏi mã nguồn.
>
> Lợi ích: mã nguồn `.c/.h` luôn **sạch**, không lẫn file trung gian; muốn build lại từ đầu chỉ cần xóa một thư mục `build/`; và `.gitignore` chỉ cần bỏ qua đúng thư mục đó.
>
> Trong `build/` có gì? `build.ninja`, các file `.o`, `.elf/.hex/.bin`, file `.map`, và `compile_commands.json` — file cuối này giúp các trình như clangd hay VS Code index code chính xác.

---

## SLIDE 32 — Divider "PHẦN 4: Ninja & tự động hóa bằng script"

> Phần 4 gồm hai nửa: hiểu vì sao Ninja build nhanh, rồi gói toàn bộ chuỗi lệnh thành một script gọi một lần.

---

## SLIDE 33 — Ninja so với Make: nhanh hơn ở đâu?

> Ninja là công cụ build thật sự chạy compiler, thay cho Make truyền thống mà nhiều bạn đã nghe. So sánh: Make đọc `Makefile` viết tay và tự dò cây phụ thuộc mỗi lần chạy — chậm khi dự án lớn. Ninja thì đọc file `build.ninja` do CMake **sinh sẵn**, đã liệt kê rõ phụ thuộc, nên chỉ việc đọc và chạy.
>
> Vì biết chính xác file nào độc lập, Ninja **tự động song song hóa** — như sơ đồ: ba file `main.c`, `i2c_handler.c`, `uart_handler.c` không phụ thuộc lẫn nhau nên được biên dịch **cùng lúc** trên nhiều nhân CPU, rút ngắn thời gian build. Đây là điểm khác biệt cốt lõi so với build tuần tự.

---

## SLIDE 34 — Đồ thị phụ thuộc: cốt lõi của build tăng dần

> Slide này giải thích vì sao build lần hai luôn nhanh hơn lần đầu. Ninja lưu một **đồ thị phụ thuộc** và **dấu thời gian** của từng file, như sơ đồ: `i2c_handler.c` và `i2c_handler.h` cùng sinh ra `i2c_handler.o`, rồi mới tới `.elf`.
>
> Hệ quả: sửa `i2c_handler.c` thì Ninja **chỉ** dịch lại `i2c_handler.o` rồi link — không đụng `main.o` hay `uart_handler.o`. Nhưng nếu sửa một file `.h` dùng chung, thì **mọi** `.o` phụ thuộc nó đều phải dịch lại. Đây chính là lý do đôi khi các bạn thấy một thay đổi nhỏ mà build lâu bất thường — vì đã chạm vào một header dùng chung.

---

## SLIDE 35 — Thực hành CLI: hai bước, hai vai trò

> Đến phần các bạn tự làm. Chỉ hai lệnh cần nhớ. `cmake -B build -G Ninja` là bước **cấu hình**, sinh ra `build.ninja`; cờ `-G Ninja` chọn Ninja làm generator. `ninja -C build` là bước **biên dịch** — tương đương `cmake --build build`.
>
> Quan trọng là khi nào chạy lại bước nào: bước cấu hình **chỉ** chạy lại khi đổi cấu trúc dự án — thêm file `.c`, sửa `CMakeLists.txt`, đổi cờ. Còn bước biên dịch chạy lại **mỗi lần sửa code**, và Ninja tự biết file nào cần build lại.
>
> *(Cho học viên tự chạy hai lệnh này; phần lớn đã build sẵn lúc check-in nên bước này nhanh, chủ yếu để quen tay gõ độc lập, không qua IDE.)*

---

## SLIDE 36 — Cảm nhận build tăng dần

> Thử ngay tại lớp cho thấm. Sau khi đã build một lần, chạy lại `ninja -C build` mà không sửa gì: Ninja in `no work to do` — không dịch lại gì cả. Rồi sửa một dòng trong `main.c`, chạy lại: Ninja chỉ dịch lại `main.o` rồi link, không đụng các file khác.
>
> Bài học: vòng lặp phát triển nhúng là **sửa code → build tăng dần → nạp**. Chính nhờ build tăng dần mà bước giữa gần như tức thì, giúp các bạn lặp thử nghiệm rất nhanh — một lợi thế mà nếu build lại từ đầu mỗi lần sẽ mất hẳn.

---

## SLIDE 37 — Vì sao gói mọi thứ vào một script?

> Chuyển sang nửa sau của Phần 4. Nhìn cột bên trái: nếu gõ tay, mỗi lần sửa code bạn phải chạy bốn lệnh — xóa build cũ, cấu hình, build, rồi nạp. Làm vài lần thì không sao, nhưng một buổi debug có thể lặp mấy chục lần, rất dễ **quên bước hoặc sai thứ tự** — ví dụ quên xóa build cũ, dẫn tới nạp nhầm firmware cũ mà tưởng mới.
>
> Cột bên phải: gói cả chuỗi vào **một script** — `.bat` trên Windows, `.sh` trên Linux. Từ đó chỉ cần **một lệnh**, luôn đúng thứ tự, ai chạy cũng ra kết quả như nhau.
>
> Bản chất script không có gì cao siêu: nó chỉ là **đóng gói một chuỗi lệnh terminal vào một file** để gọi lại. Nhưng đây là bước đầu tiên của tự động hóa có thể tái lập.

---

## SLIDE 38 — Đọc build_and_flash.bat thật — phần build

> Đây là đoạn thật từ `build_and_flash.bat` đi kèm dự án — phần build. Ba bước rõ ràng: bước một kiểm tra nếu thư mục `build` đã tồn tại thì xóa, đảm bảo build sạch; bước hai chạy `cmake -B build -G Ninja` để cấu hình; bước ba chạy `cmake --build build` để biên dịch.
>
> Đây chính là logic "dọn dẹp → cấu hình → build" — không phải ví dụ minh họa, mà lấy nguyên văn từ file thật, các bạn mở dự án ra là thấy. Nhưng có một chi tiết quan trọng ẩn ở đây mà mình tách riêng ra slide sau.

---

## SLIDE 39 — Chi tiết quan trọng: kiểm tra %ERRORLEVEL%

> Chi tiết đó là dòng `if %ERRORLEVEL% neq 0`. Sau mỗi bước, script kiểm tra biến `%ERRORLEVEL%` — bằng 0 nếu lệnh trước thành công. Nếu khác 0, script **dừng ngay** bằng `exit /b 1`.
>
> Vì sao phải dừng sớm? Vì nếu bước cấu hình lỗi mà vẫn cố build tiếp, bạn sẽ nhận một đống lỗi khó hiểu, **không liên quan** gì đến lỗi gốc — mất thời gian truy sai hướng.
>
> Và vì sao mã trả về lại quan trọng đến thế? Vì một máy chủ CI/CD dựa **hoàn toàn** vào mã trả về để biết build "pass hay fail". Một script trả về 0 trong khi thực chất đã thất bại sẽ khiến CI báo xanh nhầm — một lỗi rất nguy hiểm. Trên Linux, tương đương là `set -e` hoặc kiểm tra `$?` sau mỗi lệnh.

---

## SLIDE 40 — Giải lao

> Nghỉ ngắn. Sau giải lao là phần cuối và cũng là phần "sờ được": đưa firmware xuống board thật.

---

## SLIDE 41 — Divider "PHẦN 5: Nạp firmware qua SWD & CLI"

> Phần 5: làm sao file `.bin` nằm trên máy tính lại chạy được trên con chip STM32 gắn trên board.

---

## SLIDE 42 — Máy tính "nói chuyện" với Blue Pill bằng gì?

> Máy tính không nối trực tiếp được với chip — cần một mạch trung gian là **ST-Link**. Giao thức giữa ST-Link và chip tên là **SWD — Serial Wire Debug**, một chuẩn của ARM.
>
> Đặc điểm SWD: chỉ cần **2 dây tín hiệu** — `SWDIO` là dữ liệu, `SWCLK` là xung nhịp — cộng dây `GND` chung và dây nguồn 3.3V, tổng cộng 4 dây. Trên Blue Pill, hai chân tín hiệu là `PA13` và `PA14`.
>
> SWD dùng được cho **cả nạp code lẫn debug từng dòng khi chạy** — đây là lý do nó phổ biến hơn hẳn JTAG (cần nhiều dây hơn) trên các board nhỏ. Nói ngắn gọn: không có SWD, máy tính không có "cửa" nào để chạm vào flash bên trong chip — không nạp được mà cũng không debug được.
>
> *(Nếu có board thật, giơ lên chỉ trực tiếp bốn chân trên đầu nạp ST-Link và trên Blue Pill.)*

---

## SLIDE 43 — ST-Link đóng vai trò gì trong chuỗi?

> Slide này làm rõ vai trò ST-Link bằng sơ đồ. PC nói ngôn ngữ **USB**; MCU chỉ hiểu **SWD**. ST-Link đứng giữa, làm **bộ chuyển ngữ** giữa hai bên: nhận lệnh USB từ phần mềm trên PC, rồi thực thi qua SWD xuống chip.
>
> Cụ thể, phần mềm trên PC gửi lệnh dạng "ghi khối byte này vào địa chỉ kia", ST-Link dịch và thực hiện. Mỗi ST-Link còn có một **số serial** riêng — tham số `sn=...` — rất hữu ích khi cắm nhiều board cùng lúc và cần chỉ đích danh thiết bị nào.

---

## SLIDE 44 — "Flash" nghĩa là gì, chính xác?

> Bây giờ định nghĩa chính xác động từ "flash". **Flash là ghi dữ liệu nhị phân của file `.bin` vào đúng địa chỉ gốc của bộ nhớ Flash vật lý.** Với STM32, địa chỉ gốc đó luôn là `0x08000000` — do kiến trúc chip quy định, và khớp đúng với `ORIGIN(FLASH)` trong linker script ta đã đọc ở Phần 2.
>
> Và đây là chỗ khép vòng: sau khi ghi xong và **reset**, CPU đọc 4 byte đầu tại `0x08000000` làm stack pointer, rồi nhảy tới `Reset_Handler` — chính là hàm các bạn đã tìm thấy trong file `.map` ở hoạt động Phần 1. Cả buổi học liên kết với nhau tại đây: luồng biên dịch ở Phần 1, bộ nhớ ở Phần 2, và hành động flash ở đây — tất cả là một câu chuyện liền mạch.

---

## SLIDE 45 — Thực hành: STM32_Programmer_CLI

> Đây là lệnh nạp thật, lấy từ `build_and_flash.bat`. Đi qua từng tham số trên bảng:
>
> `-c port=SWD` — kết nối qua ST-Link, giao thức SWD.
> `-w <file> 0x08000000` — chữ `w` là write: ghi file vào đúng địa chỉ Flash gốc.
> `-v` — verify: đọc lại dữ liệu vừa ghi và so khớp, đảm bảo không có byte nào lỗi khi truyền.
> `-rst` — reset: khởi động lại MCU để chạy chương trình mới, thay vì đứng chờ.
> `sn=...` — tùy chọn, chọn đúng ST-Link theo số serial.
>
> Nhắc lại điểm mấu chốt từ Phần 1: vì `.bin` **không mang địa chỉ**, ta **bắt buộc** chỉ rõ `0x08000000` ở đây. Sai địa chỉ này, chip sẽ không khởi động đúng.
>
> *(Cho học viên tự chạy lệnh trên board thật, quan sát UART output để xác nhận chương trình mới đã chạy.)*

---

## SLIDE 46 — Tích hợp: Build → Flash → Reset trong một lệnh

> Bây giờ ghép mọi thứ. Ta thêm đúng dòng `STM32_Programmer_CLI` vừa học vào **cuối** file `build_and_flash.bat` đã có ba bước dọn dẹp – cấu hình – build từ Phần 4.
>
> Kết quả, như sơ đồ bốn khối: một file `.bat` hoặc `.sh` duy nhất, chạy **một lệnh**, làm đủ bốn bước — dọn dẹp, cấu hình CMake, build Ninja, rồi flash và reset. Từ lúc sửa một dòng code đến lúc board chạy chương trình mới chỉ còn **một lần bấm Enter**.
>
> Đây chính là **viên gạch đầu tiên** của một pipeline CI/CD trong phát triển nhúng — thứ buổi sau sẽ đi sâu.

---

## SLIDE 47 — Vì sao dùng CLI thay vì GUI?

> Một câu hỏi hay gặp: sao không dùng giao diện STM32CubeProgrammer, kéo-thả file bằng chuột cho nhanh?
>
> GUI rất tốt để **khám phá lần đầu** và hiểu công cụ — mình khuyến khích các bạn mở nó ra xem. Nhưng GUI cần **người bấm chuột**, không tự động được, và không chạy trên máy chủ không màn hình.
>
> CLI thì ngược lại: gọi được từ script, từ CI/CD, từ dây chuyền kiểm thử hàng trăm board; lặp lại **chính xác** như nhau mỗi lần; ghi được log và kiểm được mã trả về. Nói gọn: GUI dạy bạn *hiểu*, CLI để bạn *tự động hóa* — một kỹ sư nhúng dùng cả hai đúng lúc.

---

## SLIDE 48 — Tổng kết: toàn bộ pipeline trong một hình

> Nhìn lại toàn bộ hành trình trong một sơ đồ: từ `.c`/`.h`, qua `arm-gcc`, ra `.o`, qua linker cùng file `.ld`, ra `.elf`/`.bin`, và cuối cùng board Blue Pill chạy code mới. Phần biên dịch do **CMake và Ninja** lo, phần nạp do **STM32_Programmer_CLI** lo — và cả khung màu cam đứt nét này có thể gói trọn trong **một script**.
>
> Bước xa hơn: thay vì bạn tự chạy script trên máy mình, hãy tưởng tượng một **máy chủ tự chạy chính script này mỗi khi có ai đó đẩy code mới lên**. Đó chính là **CI/CD** cho firmware — nội dung buổi tiếp theo.

---

## SLIDE 49 — Tổng kết buổi học

> Điểm lại năm ý chính, đọc theo slide:
> - Luồng biên dịch: preprocess → compile → assemble → link, và ý nghĩa của `.elf/.bin/.hex`.
> - Bộ nhớ và linker script: FLASH/RAM, các section, LMA so với VMA, và trình tự startup sau reset.
> - CMake: mô tả dự án một lần, độc lập IDE; file toolchain cô lập việc "build cho chip nào".
> - Ninja và script: build song song, tăng dần; đóng gói chuỗi lệnh thành một lệnh, có kiểm mã trả về.
> - SWD và STM32_Programmer_CLI: nạp `.bin` vào `0x08000000` rồi reset, toàn bộ bằng dòng lệnh.
>
> Bài tập về nhà: tự viết hoàn chỉnh `build_and_flash.bat` hoặc `.sh` cho dự án `i2c_demo_baremetal` trên board của mình, đủ bốn bước và **có kiểm tra mã lỗi ở mỗi bước**. Mình sẽ review vào đầu buổi sau.

---

## SLIDE 50 — Bảng tra lỗi thường gặp

> Trước khi kết thúc, mình để lại một bảng tra cứu để các bạn dùng khi tự thực hành. Cách đọc bảng theo đúng tinh thần cả buổi: nhìn thông báo, xác định **tầng** — môi trường, compile, link, hay nạp — rồi mới sửa.
>
> Vài dòng đáng nhớ: `command not found` là lỗi PATH; `undefined reference` là thiếu file trong `target_sources`; `region FLASH overflowed` là firmware quá to, bật `-Os` hoặc `--gc-sections`; `No STLINK detected` là vấn đề cáp hoặc driver; còn nạp xong mà board không chạy thì kiểm lại địa chỉ `0x08000000` hoặc xem đã có `-rst` chưa.
>
> Quy tắc chung, cũng là câu chốt của buổi: luôn đọc **dòng lỗi đầu tiên**, đừng cuộn thẳng xuống cuối.

---

## SLIDE 51 — Cảm ơn

> Cảm ơn cả lớp đã theo dõi và thực hành tích cực. Có câu hỏi gì thêm không? ... Hẹn gặp lại ở buổi tiếp theo — chúng ta sẽ biến chính script hôm nay thành một pipeline CI/CD tự động chạy trên máy chủ.

---

## Ghi chú cho giảng viên

- **Chuẩn bị trước giờ dạy:** board Blue Pill + ST-Link đã nạp thử sẵn một lần để chắc chắn phần cứng hoạt động; máy chiếu terminal đủ lớn để lớp đọc được lệnh.
- **Điểm dễ nghẽn nhất:** Phần kiểm tra môi trường và check-in đầu giờ (không có slide riêng, ngay trước Slide 5) — nếu nhiều bạn lỗi PATH, xử lý dứt điểm ở đây, đừng để dồn sang các phần sau. Nếu cần rút gọn, có thể tinh giản phần thảo luận ở Slide 14 (soi kích thước) thay vì cắt Phần 5, vì Phần 5 là trọng tâm thực hành với board thật.
- **Nhịp giảng:** Phần 1 và 2 nặng khái niệm — nên hỏi lại lớp thường xuyên. Phần 3, 4, 5 nặng thực hành — nên để học viên tự gõ lệnh, giảng viên đi hỗ trợ.
- **Toàn bộ lệnh, tên file và địa chỉ bộ nhớ trong script này đều lấy nguyên văn từ dự án `i2c_demo_baremetal`** (`CMakeLists.txt`, `cmake/gcc-arm-none-eabi.cmake`, `STM32F103XX_FLASH.ld`, `build_and_flash.bat`) — nên khi học viên mở file ra đối chiếu sẽ khớp 100%.
