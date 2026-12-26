# AIRA — Proof of Concept (PoC)

Repository PoC del gruppo **Astrum** per il progetto **AIRA (AI Requests Automation)** — corso di Ingegneria del Software, UniPD.

## Servizi in `docker-compose.yml`

| Servizio | Porte locali | Scopo |
| :--- | :--- | :--- |
| **PostgreSQL** (`postgres:16-alpine`) | `5432` | Database per salvare le richieste elaborate |
| **GreenMail** (`greenmail/standalone`) | `3025` (SMTP), `3143` (IMAP) | Casella e-mail locale di test (ricezione SMTP + lettura IMAP) |
| **Whisper** (`hwdsl2/whisper-server`) | `9000` | Speech-to-Text per trascrivere file audio/note vocali |
