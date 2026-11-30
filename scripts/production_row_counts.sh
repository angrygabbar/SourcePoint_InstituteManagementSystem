#!/usr/bin/env bash
set -Eeuo pipefail
: "${INSTITUTE_POSTGRES_CONTAINER:?Set INSTITUTE_POSTGRES_CONTAINER}"

query=$(cat <<'SQL'
SELECT 'institutes=' || count(*)::text FROM institutes
UNION ALL SELECT 'branches=' || count(*)::text FROM branches
UNION ALL SELECT 'users=' || count(*)::text FROM users
UNION ALL SELECT 'students=' || count(*)::text FROM students
UNION ALL SELECT 'teachers=' || count(*)::text FROM teachers
UNION ALL SELECT 'enrollments=' || count(*)::text FROM student_enrollments
UNION ALL SELECT 'class_sessions=' || count(*)::text FROM class_sessions
UNION ALL SELECT 'attendance=' || count(*)::text FROM student_attendance
UNION ALL SELECT 'invoices=' || count(*)::text FROM invoices
UNION ALL SELECT 'payments=' || count(*)::text FROM payments
UNION ALL SELECT 'documents=' || count(*)::text FROM documents
UNION ALL SELECT 'materials=' || count(*)::text FROM materials
UNION ALL SELECT 'submissions=' || count(*)::text FROM submissions
UNION ALL SELECT 'exam_results=' || count(*)::text FROM exam_results
ORDER BY 1;
SQL
)

docker exec "$INSTITUTE_POSTGRES_CONTAINER" sh -c \
  'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -At -c "$1"' _ "$query"
