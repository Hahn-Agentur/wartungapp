#!/usr/bin/env bash
#
# Legt Cloud-Monitoring-Alarme für die Wartungs-API an (idempotent).
#
# Dies ist eine Vorlage: Passe SERVICE/Projekt bei Bedarf an. Der Alarmzustand
# ist auch ohne Benachrichtigungskanal im Monitoring-Dashboard sichtbar.
#
# Voraussetzungen:
#   - gcloud angemeldet und Projekt gesetzt:
#       gcloud config set project wartungmanagement
#   - Rolle roles/monitoring.editor
#
# Aufruf aus dem Repo-Wurzelverzeichnis:
#   bash backend/scripts/monitoring-alerts.sh
#
# Optional: E-Mail-Kanal-ID mitgeben, dann wird benachrichtigt:
#   NOTIFICATION_CHANNEL=projects/<projekt>/notificationChannels/<id> \
#     bash backend/scripts/monitoring-alerts.sh

set -euo pipefail

SERVICE="${SERVICE:-wartungs-api}"
NOTIFICATION_CHANNEL="${NOTIFICATION_CHANNEL:-}"

anlegen() {
  local name="$1"
  local filter="$2"

  # Vorhandene Policy mit gleichem Anzeigenamen entfernen (idempotent).
  local vorhanden
  vorhanden="$(gcloud monitoring policies list \
    --filter="displayName=\"$name\"" --format='value(name)' 2>/dev/null \
    | head -n1 || true)"
  if [[ -n "$vorhanden" ]]; then
    echo "Ersetze vorhandenen Alarm: $name"
    gcloud monitoring policies delete "$vorhanden" --quiet
  else
    echo "Lege Alarm an: $name"
  fi

  local datei
  datei="$(mktemp)"
  trap 'rm -f "$datei"' RETURN
  cat >"$datei" <<JSON
{
  "displayName": "$name",
  "combiner": "OR",
  "conditions": [
    {
      "displayName": "$name",
      "conditionMatchedLog": { "filter": "$filter" }
    }
  ],
  "alertStrategy": { "autoClose": "1800s" }
}
JSON

  if [[ -n "$NOTIFICATION_CHANNEL" ]]; then
    gcloud monitoring policies create --policy-from-file="$datei" \
      --notification-channels="$NOTIFICATION_CHANNEL" --quiet
  else
    gcloud monitoring policies create --policy-from-file="$datei" --quiet
  fi
}

# 1) Fehlerhafte Anfragen (5xx) – strukturierte Logs mit severity=ERROR.
anlegen "Wartungs-API: 5xx-Fehler" \
  "resource.type=\"cloud_run_revision\" resource.labels.service_name=\"$SERVICE\" severity=ERROR jsonPayload.status>=500"

# 2) Datenbank nicht erreichbar – /health antwortet mit 503.
anlegen "Wartungs-API: Datenbank down" \
  "resource.type=\"cloud_run_revision\" resource.labels.service_name=\"$SERVICE\" jsonPayload.pfad=\"/health\" jsonPayload.status=503"

echo "Fertig. Hinweis: Latenz-Alarme (p95) benötigen eine metrikbasierte"
echo "Policy und lassen sich am einfachsten in der Cloud-Console anlegen."
