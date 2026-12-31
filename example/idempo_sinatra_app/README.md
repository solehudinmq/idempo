# README

This is an example of a Sinatra application using the gem 'idempo'.

## Set up a gem in your Sinatra application :
```bash
open terminal
cd example/idempo_sinatra_app
bundle install
```

## Run your Sinatra application :
```bash
REDIS_URL="redis://localhost:6379/0" bundle exec puma -p 4567 config.ru
```

## Test API with curl :
* API App health check : 
```bash
curl -i http://localhost:4567/health
```

* API Charge - Idempotent (first request) : 
```bash
curl -i -X POST http://localhost:4567/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: charge-20261230-001" \
  -d '{"order_id":"ord-1","amount":50000,"currency":"IDR"}'
```

* API Charge - Idempotent (second request with the same key & body [replayed from cache -> X-Idempotent-Replayed: true]) :
```bash
curl -i -X POST http://localhost:4567/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: charge-20261230-001" \
  -d '{"order_id":"ord-1","amount":50000,"currency":"IDR"}'
```

* API Charge - Idempotent (same key but different body [422 Unprocessable Entity]) :
```bash
curl -i -X POST http://localhost:4567/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: charge-20261230-001" \
  -d '{"order_id":"ord-1","amount":99000,"currency":"IDR"}'
```

* API Charge - Idempotent (invalid payload at the application level [422]) :
```bash
curl -i -X POST http://localhost:4567/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: charge-20261230-invalid" \
  -d '{"order_id":"","amount":-10}'
```

* API Capture Charge - Idempotent (first request) : 
```bash
curl -i -X PATCH http://localhost:4567/v1/charges/ch_12345/capture \
  -H "Idempotency-Key: capture-ch_12345-001"
```

* API Capture Charge - Idempotent (second request [replay from cache]) : 
```bash
curl -i -X PATCH http://localhost:4567/v1/charges/ch_12345/capture \
  -H "Idempotency-Key: capture-ch_12345-001"
```

* API UPDATE CHARGE - Idempotent (first request) : 
```bash
curl -i -X PUT http://localhost:4567/v1/charges/ch_12345 \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: update-ch_12345-001" \
  -d '{"metadata":{"invoice":"INV-2026-09","channel":"mobile"}}'
```

* API UPDATE CHARGE - Idempotent  (second request [replay from cache]) : 
```bash
curl -i -X PUT http://localhost:4567/v1/charges/ch_12345 \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: update-ch_12345-001" \
  -d '{"metadata":{"invoice":"INV-2026-09","channel":"mobile"}}'
```