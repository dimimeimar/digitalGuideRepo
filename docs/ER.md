# ER της βάσης v2 (Supabase / Postgres)

Το σχήμα υλοποιείται στο `supabase/migrations/0001_schema.sql`. Χωρίς credentials η εφαρμογή διαβάζει `assets/data/*.json`, με κλειδιά ίδια με τις στήλες εδώ (π.χ. `zone_id`, `pos_x`, `visit_minutes`).

Αλλαγές v3: στο `exhibits` προστέθηκαν `slug` (σταθερό κλειδί, μοναδικό) και `description` (σύντομη περιγραφή). Προστέθηκε και ο πίνακας `obstacles` (ορθογώνια εμπόδια για τη διαδρομή πλοήγησης, `migrations/0002_obstacles.sql`). Ο κατάλογος διαβάζεται και από ανώνυμους χρήστες, ώστε να φορτώνει πριν το login.

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : has
    PROFILES ||--o{ USER_INTERESTS : declares
    TAGS ||--o{ USER_INTERESTS : in
    TAGS ||--o{ EXHIBIT_TAGS : in
    EXHIBITS ||--o{ EXHIBIT_TAGS : has
    ZONES ||--o{ EXHIBITS : contains
    ZONES ||--o{ ANCHOR_MARKERS : has
    ZONES ||--o{ OBSTACLES : has
    EXHIBITS ||--o{ EXHIBIT_IMAGES : has
    EXHIBITS ||--o{ EXHIBIT_CONTENTS : has
    PROFILES ||--o{ SCANS : makes
    EXHIBITS ||--o{ SCANS : in
    PROFILES ||--o{ FAVORITES : saves
    EXHIBITS ||--o{ FAVORITES : in
    PROFILES ||--o{ VISIT_PLANS : owns
    VISIT_PLANS ||--o{ VISIT_PLAN_ITEMS : contains
    EXHIBITS ||--o{ VISIT_PLAN_ITEMS : in

    AUTH_USERS {
        uuid id PK
        text email
    }
    PROFILES {
        uuid id PK, FK
        text display_name
        text avatar_url
        text role "visitor | admin"
        text language
        timestamptz created_at
    }
    ZONES {
        bigint id PK
        text name
        text floor_plan_path
        real width_m
        real depth_m
        double lat "nullable, εξωτερικός χώρος"
        double lng "nullable"
    }
    ANCHOR_MARKERS {
        bigint id PK
        bigint zone_id FK
        text image_path
        real width_cm
        real pos_x
        real pos_y
        real heading_deg
    }
    OBSTACLES {
        bigint id PK
        bigint zone_id FK
        text label
        real x "πάνω αριστερή γωνία, μέτρα"
        real y
        real w
        real h
    }
    EXHIBITS {
        bigint id PK
        text slug UK
        bigint zone_id FK
        text kind "exhibit | booth"
        text title
        text creator
        text period
        text description
        real pos_x
        real pos_y
        int visit_minutes
        boolean is_published
        timestamptz created_at
    }
    TAGS {
        bigint id PK
        text name UK
    }
    USER_INTERESTS {
        bigint id PK
        uuid user_id FK
        bigint tag_id FK
        real weight
    }
    EXHIBIT_TAGS {
        bigint id PK
        bigint exhibit_id FK
        bigint tag_id FK
    }
    EXHIBIT_IMAGES {
        bigint id PK
        bigint exhibit_id FK
        text storage_path
        real width_cm
        boolean is_primary
        real_array embedding "προαιρετικό, για το δικό μας μοντέλο"
        text model_version
    }
    EXHIBIT_CONTENTS {
        bigint id PK
        bigint exhibit_id FK
        text type "text | audio | video | model3d"
        text language
        text body
        text url
        int sort_order
    }
    SCANS {
        bigint id PK
        uuid user_id FK
        bigint exhibit_id FK
        real confidence
        timestamptz scanned_at
    }
    FAVORITES {
        bigint id PK
        uuid user_id FK
        bigint exhibit_id FK
        timestamptz created_at
    }
    VISIT_PLANS {
        bigint id PK
        uuid user_id FK
        int available_minutes
        timestamptz created_at
    }
    VISIT_PLAN_ITEMS {
        bigint id PK
        bigint plan_id FK
        bigint exhibit_id FK
        int position
        timestamptz visited_at
    }
```

## Κανόνες

- Unique: user_interests(user_id, tag_id), exhibit_tags(exhibit_id, tag_id), favorites(user_id, exhibit_id), visit_plan_items(plan_id, position).
- Το AUTH_USERS το διαχειρίζεται το Supabase (schema auth). Το profiles δημιουργείται με trigger στην εγγραφή.
- RLS: κάθε χρήστης βλέπει και αλλάζει μόνο τα δικά του scans, favorites, user_interests, visit_plans και visit_plan_items. Εκθέματα, ζώνες, anchor_markers και περιεχόμενα είναι read-only για τους χρήστες (και για ανώνυμους) και εγγράψιμα μόνο από role = admin. Ο χρήστης δεν αλλάζει το δικό του role.
- Τα 3D μοντέλα (GLB) αποθηκεύονται ως `exhibit_contents` με type = model3d και url στο Storage.
