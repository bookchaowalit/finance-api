# 06 — C4 Container

ทางเข้ารวมของชุดการเงิน ตอบมุมมองที่ต้องใช้หลายบริการการเงินพร้อมกันในครั้งเดียว ไม่เก็บข้อมูลและไม่ถือกุญแจออก token ของผู้ใช้ เมื่อเปิดระบบบัตรผ่านจะถือกุญแจของบริการเองไว้ขอ token จาก platform-identity ขั้นตอนธุรกิจอยู่ใน [01](01-business-process.md)

อ่านจาก commit `ca5e2dd379` เมื่อ 2026-12-31

```mermaid
flowchart TB
  WEB["finance-suite-web"]
  ID["platform-identity"]
  subgraph RW["Railway project finance-api"]
    API["finance-api: FastAPI, /health, หลับเมื่อไม่มีคนใช้"]
  end
  GW["edge gateway"]
  CELLS["10 บริการการเงิน แต่ละตัวมีฐานข้อมูลเอง"]
  CR["platform-credits: บัตรผ่านรายเดือน"]
  WEB -->|HTTPS, Bearer JWT ของผู้ใช้| API
  ID -->|ถามสิทธิ์บัตรผ่าน| API
  API -->|ส่ง token ของผู้ใช้ต่อ| GW
  GW --> CELLS
  API -->|token ของบริการเอง| CR
```

## ส่วนประกอบ

| ส่วน | รันที่ไหน | ทำอะไร |
|---|---|---|
| `finance-api` | Railway | ตรวจ token, เรียกบริการการเงินพร้อมกัน, คำนวณยอดเป็นทศนิยมตรงตัวแยกตามสกุลเงิน |
| `cells.py` | ในโปรแกรม | อ่านจากแต่ละบริการ รอตัวละไม่เกิน 20 วินาทีโดยปริยาย |
| `billing.py` | ในโปรแกรม | บัตรผ่านรายเดือนบน platform-credits |

## ข้อมูล

- ไม่มีฐานข้อมูล ข้อมูลทั้งหมดอยู่ในบริการการเงินแต่ละตัว
- ส่งออกข้อมูลและลบข้อมูลของผู้ใช้ทำผ่านบริการเหล่านั้น ส่งออกไม่ครบจะตอบ 502 ไม่ส่งข้อมูลบางส่วน

## เมื่อบางส่วนล่ม

| ล่ม | ผล |
|---|---|
| บริการการเงินตัวเดียว | เฉพาะส่วนที่ใช้ตัวนั้นขึ้น `ok: false` ส่วนอื่นยังแสดง ยกเว้น net-worth ที่ไม่ตอบทั้งก้อนเมื่อ accounts, transactions, investments, assets หรือ liabilities ตัวใดตัวหนึ่งล่ม |
| platform-credits | หน้าดูข้อมูลยังดูได้ (fail open) เพื่อไม่ให้คนที่จ่ายแล้วถูกกัน แต่การซื้อบัตร เติมเงิน ดูสถานะบัตร และการถามสิทธิ์จาก platform-identity ตอบ 503 |
| edge gateway | ดึงข้อมูลไม่ได้ทุกส่วน แต่ `/health` ยังตอบปกติ |

## ปล่อยและย้อนกลับ

รวมเข้า `main` แล้ว Railway ปล่อยเองหลัง CI ผ่าน ย้อนกลับด้วยการ redeploy รุ่นก่อนใน Railway ไม่มีฐานข้อมูลจึงไม่มี migration

Sources: `README.md`, `AGENTS.md`, `.railway/railway.ts`, `src/finance_api/app.py`, `cells.py`, `views.py`, `billing.py`, `docs/diagrams/01-business-process.md`
