1. Set up a gem in your Sinatra application :
    - open terminal
    - cd example/idempo_sinatra_app
    - bundle install

2. Run your Sinatra application :
    - REDIS_URL="redis://localhost:6379/0" bundle exec puma -p 4567 config.ru

3. Test API with curl :
    - API App health check : 
    curl -i http://localhost:4567/health
    
    =============================
    # Example of POST idempotency
    =============================

    - API Charge - Idempotent (first request) : 
    curl -i -X POST http://localhost:4567/v1/charges \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: charge-20261230-001" \
    -d '{"order_id":"ord-1","amount":50000,"currency":"IDR"}'

    - API Charge - Idempotent (second request with the same key & body [replayed from cache -> X-Idempotent-Replayed: true]) :
    curl -i -X POST http://localhost:4567/v1/charges \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: charge-20261230-001" \
    -d '{"order_id":"ord-1","amount":50000,"currency":"IDR"}'

    - API Charge - Idempotent (same key but different body [422 Unprocessable Entity]) : 
    curl -i -X POST http://localhost:4567/v1/charges \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: charge-20261230-001" \
    -d '{"order_id":"ord-1","amount":99000,"currency":"IDR"}'

    - API Charge - Idempotent (invalid payload at the application level [422]) :
    curl -i -X POST http://localhost:4567/v1/charges \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: charge-20261230-invalid" \
    -d '{"order_id":"","amount":-10}'

    ==============================
    # Example of PATCH idempotency
    ==============================

    - API Capture Charge - Idempotent (first request) : 
    curl -i -X PATCH http://localhost:4567/v1/charges/ch_12345/capture \
    -H "Idempotency-Key: capture-ch_12345-001"

    - API Capture Charge - Idempotent (second request [replay from cache]) : 
    curl -i -X PATCH http://localhost:4567/v1/charges/ch_12345/capture \
    -H "Idempotency-Key: capture-ch_12345-001"

    ============================
    # Example of PUT idempotency
    ============================

    - API UPDATE CHARGE - Idempotent (first request) : 
    curl -i -X PUT http://localhost:4567/v1/charges/ch_12345 \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: update-ch_12345-001" \
    -d '{"metadata":{"invoice":"INV-2026-09","channel":"mobile"}}'

    - API UPDATE CHARGE - Idempotent  (second request [replay from cache]) : 
    curl -i -X PUT http://localhost:4567/v1/charges/ch_12345 \
    -H "Content-Type: application/json" \
    -H "Idempotency-Key: update-ch_12345-001" \
    -d '{"metadata":{"invoice":"INV-2026-09","channel":"mobile"}}'