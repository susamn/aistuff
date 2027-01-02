# When to Mock

Mock at **system boundaries** only:
- External APIs (payment, email, third-party services)
- Databases (prefer a test DB when feasible)
- Time / randomness
- File system (when isolation is needed)

Do **not** mock:
- Your own classes or modules
- Internal collaborators
- Anything you control

## Designing for Mockability

At system boundaries, design interfaces that are easy to mock:

**1. Use dependency injection**

Pass external dependencies in rather than creating them internally:

```typescript
// Easy to mock
function processPayment(order, paymentClient) {
  return paymentClient.charge(order.total);
}

// Hard to mock
function processPayment(order) {
  const client = new StripeClient(process.env.STRIPE_KEY);
  return client.charge(order.total);
}
```

**2. Prefer SDK-style interfaces over generic fetchers**

Expose one specific function per external operation instead of a single generic fetcher with conditional logic:

```typescript
// GOOD: Each function is independently mockable with a clear shape
const api = {
  getUser: (id) => fetch(`/users/${id}`),
  getOrders: (userId) => fetch(`/users/${userId}/orders`),
  createOrder: (data) => fetch('/orders', { method: 'POST', body: data }),
};

// BAD: Mocking requires conditional branching inside the mock
const api = {
  fetch: (endpoint, options) => fetch(endpoint, options),
};
```
