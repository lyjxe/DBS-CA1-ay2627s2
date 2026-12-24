document.addEventListener("DOMContentLoaded", async () => {
  const reviewId = new URLSearchParams(window.location.search).get("id");
  if (!reviewId || !/^\d+$/.test(reviewId)) {
    setReviewMessage("Choose a review from My reviews to edit it.", true);
    return;
  }

  try {
    const data = await reviewApi("/api/review/retrieve/all");
    const review = data.reviews.find((item) => String(item.id) === reviewId);
    if (!review) {
      setReviewMessage("Review not found.", true);
      return;
    }
    document.getElementById("rating").value = review.rating;
    document.getElementById("reviewText").value = review.reviewText;
  } catch (err) {
    setReviewMessage(err.message, true);
    return;
  }

  document.getElementById("reviewForm").addEventListener("submit", async (event) => {
    event.preventDefault();
    const button = event.currentTarget.querySelector("button[type='submit']");
    button.disabled = true;
    try {
      await reviewApi(`/api/review/update/${reviewId}`, {
        method: "PUT",
        body: JSON.stringify({
          rating: Number(document.getElementById("rating").value),
          reviewText: document.getElementById("reviewText").value,
        }),
      });
      window.location.href = "/review/retrieve/all";
    } catch (err) {
      setReviewMessage(err.message, true);
      button.disabled = false;
    }
  });
});
