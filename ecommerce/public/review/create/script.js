document.addEventListener("DOMContentLoaded", async () => {
  const productSelect = document.getElementById("productId");
  const selectedProductId = localStorage.getItem("selectedProductId");
  try {
    const data = await reviewApi("/api/product/retrieve/all");
    productSelect.replaceChildren();
    data.products.forEach((product) => {
      const option = document.createElement("option");
      option.value = product.id;
      option.textContent = product.name;
      productSelect.appendChild(option);
    });
    if (selectedProductId) productSelect.value = selectedProductId;
  } catch (err) {
    setReviewMessage(err.message, true);
  }

  document.getElementById("reviewForm").addEventListener("submit", async (event) => {
    event.preventDefault();
    const button = event.currentTarget.querySelector("button[type='submit']");
    button.disabled = true;
    try {
      await reviewApi("/api/review/create", {
        method: "POST",
        body: JSON.stringify({
          productId: Number(productSelect.value),
          rating: Number(document.getElementById("rating").value),
          reviewText: document.getElementById("reviewText").value,
        }),
      });
      localStorage.removeItem("selectedProductId");
      localStorage.removeItem("selectedProductName");
      window.location.href = "/review/retrieve/all";
    } catch (err) {
      setReviewMessage(err.message, true);
      button.disabled = false;
    }
  });
});
