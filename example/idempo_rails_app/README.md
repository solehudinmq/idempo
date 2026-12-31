# README

This is an example of a Rails application using the gem 'idempo'.

## Set up a gem in your Rails application :
```bash
open terminal
cd example/idempo_rails_app
bundle install
```

## Run your Rails application :
```bash
    REDIS_URL="redis://localhost:6379/0" bundle exec rails server -p 3000
```

### Test API with curl :
*  API App health check : 
```bash
curl -i http://localhost:3000/health
```

* API Charge - Idempotent (first request) : 
```bash
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-charge-20261231-001" \
  -d '{"order_id":"ord-100","amount":75000,"currency":"IDR"}'
```

* API Charge - Idempotent (second request with the same key & body [replayed from cache -> X-Idempotent-Replayed: true]) : 
```bash
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-charge-20261231-001" \
  -d '{"order_id":"ord-100","amount":75000,"currency":"IDR"}'
```

* API Charge - Idempotent (Same key but different body [422 Unprocessable Entity]) :
```bash
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-charge-20261231-001" \
  -d '{"order_id":"ord-100","amount":90000,"currency":"IDR"}'
```

* API Charge - Idempotent (validation failed in controller [422]) :
```bash
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-charge-invalid" \
  -d '{"order_id":"","amount":0}'
```

* API Capture Charge - Idempotent (first request) : 
```bash
curl -i -X PATCH http://localhost:3000/api/v1/charges/ch_999/capture \
  -H "Idempotency-Key: rails-capture-20261231-001"
```

* API Capture Charge - Idempotent (second request with the same key [replay from cache]) : 
```bash
curl -i -X PATCH http://localhost:3000/api/v1/charges/ch_999/capture \
  -H "Idempotency-Key: rails-capture-20261231-001"
```

* Concurrent Request Simulation (409 Conflict) :
```bash
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-race-001" \
  -d '{"order_id":"ord-race","amount":25000,"currency":"IDR"}' &
curl -i -X POST http://localhost:3000/api/v1/charges \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: rails-race-001" \
  -d '{"order_id":"ord-race","amount":25000,"currency":"IDR"}' &
wait
```