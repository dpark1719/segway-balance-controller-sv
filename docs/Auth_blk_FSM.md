# Authentication FSM
G: rx_rdy && rx_data == 8'h47. S: rx_rdy && rx_data == 8'h53.
N: rx_rdy && rx_data != 8'h53. R: rider_off.
Conditions in each state are mutually exclusive. Reset from any state goes OFF.

```mermaid
stateDiagram-v2
    [*] --> OFF: !rst_n
    OFF --> OFF: !G
    OFF --> AUTHORIZED: G
    AUTHORIZED --> AUTHORIZED: !S
    AUTHORIZED --> OFF: S && R
    AUTHORIZED --> STOP_PENDING: S && !R
    STOP_PENDING --> AUTHORIZED: N
    STOP_PENDING --> OFF: !N && R
    STOP_PENDING --> STOP_PENDING: !N && !R
    OFF: pwr_up = 0
    AUTHORIZED: pwr_up = 1
    STOP_PENDING: pwr_up = 1
```

The literal last-reception rule makes a new non-S byte cancel STOP_PENDING.
Rider presence alone never powers on, and rider_off alone cannot power down
AUTHORIZED. Every received byte is acknowledged to clear rx_rdy.
